%% PROMISE Asynchronous Promise Class
% Implements Promise/A+ pattern for handling asynchronous operations.
%
% This class provides a robust implementation of promises for managing
% asynchronous operations, including:
% - Promise state transitions (pending/fulfilled/rejected)
% - Promise chaining with then/catch
% - Error propagation
% - Static helpers for promise composition
%
% Properties:
%   State         - Current promise state (Ready/Running/Finished/Failed/Cancelled)
%   Results       - Resolved promise value
%   Error         - Rejection reason if failed
%   UserData      - Custom user data storage
%
% Methods:
%   promise       - Create new promise
%   then          - Chain success handler
%   catcherr        - Chain error handler
%   cancel        - Cancel promise execution
%
% Static Methods:
%   resolve       - Create pre-resolved promise
%   reject        - Create pre-rejected promise
%   all           - Wait for all promises
%   any           - Wait for first resolved promise
%
% Events:
%   PromiseResolved  - Fired when promise fulfills
%   PromiseRejected  - Fired when promise rejects
%
% Examples:
%   % Basic promise usage
%   p = async.promise(@(resolve,reject) ...
%       if success
%           resolve(result);
%       else
%           reject(error);
%       end
%   );
%
%   % Promise chaining
%   async.promise(@doAsync)
%       .then(@processResult)
%       .catcherr(@handleError)
%       .then(@cleanup);
%
%   % Static helpers
%   p1 = async.promise.resolve(123);
%   p2 = async.promise.reject(error);
%   all = async.promise.all([p1,p2]);
%   any = async.promise.any([p1,p2]);
%
% See also:
%   ASYNC.FUTURE, ASYNC.TASK, ASYNC.EVENT

classdef (Sealed) promise < async.core.future
	properties (GetAccess = public, SetAccess = immutable)
		Function    function_handle  % Function to execute
	end
	
	% Public events
    events (ListenAccess = public, NotifyAccess = private)
        PromiseResolved   % Fired on fulfillment
        PromiseRejected   % Fired on rejection
    end
    
    % Private properties
    properties (Access = private, Transient)
        isThenPromise     logical         % Flag for then chain
        taskListener      event.listener   % Task state listener
    end

    % Static promise factory methods
    methods (Access = public, Static)
        % Create pre-resolved promise
        function this = resolve(results)
            arguments
                results = []
            end

            this = async.promise(@resolveFcn, results);

            function resolveFcn(resolve, ~)
                resolve(results);
            end
        end
        
        % Create pre-rejected promise  
        function this = reject(error)
            arguments
                error = []
            end

            this = async.promise(@rejectFcn, error);

            function rejectFcn(~, reject)
                reject(error);
            end
        end

        % Wait for first resolved promise
        function this = any(promise)
            arguments
                promise(1,:) async.core.future
            end

            if isempty(promise)
                this = async.promise.resolve([]);
            elseif isscalar(promise)
                this = promise;
            else
                this = async.promise(@anyPromise);
            end

            function anyPromise(resolve, reject)
                P = promise.then(@afterEach);
                P = P.catcherr(@afterError);

                function out = afterEach(results)
                    out = [];
                    resolve(results);
                end

                function out = afterError(error)
                    out = [];
                    reject(error);
                end
            end
        end
        
        % Wait for all promises to complete
        function this = all(promise)
            arguments
                promise(1,:) async.core.future
            end

            if isempty(promise)
                this = async.promise.resolve([]);
            elseif isscalar(promise)
                this = promise;
            else
                this = async.promise(@allPromises);
            end

            function allPromises(resolve, reject)
                flag = false(size(promise));
                results = cell(size(promise));
                P = async.promise.empty;
                for i = 1:length(promise)
                    P(i) = promise(i).then(@afterEach, i);
                    P(i) = P(i).catcherr(@afterError);
                end

                function out = afterEach(promResults, idx)
                    out = [];
                    flag(idx) = true;
                    results{idx} = promResults;
                    if all(flag)
                        resolve(results);
                    end
                end

                function out = afterError(error)
                    out = [];
                    reject(error);
                end
            end
        end
    end

    % Instance methods
    methods
        % Promise constructor
        % Inputs:
        %   varargin - Either:
        %              - Executor function(resolve,reject)
        %              - Promise to chain with callback
        function this = promise(varargin)
            if nargin && isa(varargin{1}, 'function_handle')
                promise = [];
                this.isThenPromise = true;
                this.Function = varargin{1};
            else
                [promise, this.isThenPromise, this.Function] = chainPromiseArgs(varargin{:});
            end

            if isempty(promise)
                this.State = async.state.Running;
                this.Function(@this.resolveProm, @this.rejectProm);
            else
                this.State = async.state.Waiting;
                if promise.State >= async.state.Finished
                    startPromise(this, promise);
                else
                    this.taskListener = subscribe(promise, @this.startPromise);
                end
            end
        end
    end

    % Private implementation methods  
    methods (Access = private)
        % Start chained promise execution
        function startPromise(this, task, ~)
            switch task.State
                case async.state.Finished
                    if this.isThenPromise
                        runPromise(this, task.Results);
                    else
                        resolveFuture(this, task.Results);
                    end
                case {async.state.Failed, async.state.Cancelled}
                    if this.isThenPromise
                        rejectFuture(this, task.Error);
                    else
                        runPromise(this, task.Error);
                    end
            end
        end

        % Execute promise callback
        function runPromise(this, arg)
            this.State = async.state.Running;
            try
                results = this.Function(arg);
                resolveFuture(this, results);
            catch err
                rejectFuture(this, err);
            end
        end

        % Handle resolve callback
        function resolveProm(this, results)
            if this.State == async.state.Running
                resolveFuture(this, results);
            end
        end

        % Handle reject callback
        function rejectProm(this, error)
            if this.State == async.state.Running
                rejectFuture(this, error);
            end
        end
    end

    % Protected override methods
    methods (Access = protected)
        % Handle promise cancellation
        function cancelPromise(this)
            delete(this.taskListener);
            cancelFuture(this);
        end

        % Handle successful resolution
        function promiseResolved(this)
            notify(this, 'PromiseResolved', async.event('Results', this.Results));
        end

        % Handle promise rejection
        function promiseRejected(this)
            notify(this, 'PromiseRejected', async.event('Error', this.Error));
        end
    end
end

% Helper function for promise chaining
function [promise, isThenPromise, fcn] = chainPromiseArgs(promise, isThenPromise, fcn)
    arguments
        promise(1,1)		async.core.future
        isThenPromise(1,1)	logical
        fcn(1,1)			function_handle
	end
end