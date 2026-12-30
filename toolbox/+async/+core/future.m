%% FUTURE Abstract Base Class for Asynchronous Operations

classdef (Abstract) future < handle & matlab.mixin.Heterogeneous
	properties (GetAccess = public, SetAccess = protected, AbortSet, SetObservable)
		State(1,1)  async.state = async.state.Idle
	end

	properties (GetAccess = public, SetAccess = private)
		Results     = []                % Operation results
		Error       = MException.empty  % Error information
	end

	events (ListenAccess = private, NotifyAccess = private)
		FutureCompleted
	end

	methods
		function delete (this)
			cancel(this);
		end
	end

	methods (Access = public, Sealed)
		function f = eq (this, that)
			f = eq@handle(this, that);
		end

		% Add state change listener
		% Inputs:
		%   arg1 - Callback function or state enum
		%   arg2 - (optional) Callback function if arg1 is state
		% Returns:
		%   L    - Listener handle
		function [varargout] = subscribe (this, fcn)
			arguments
				this(1,:)	async.core.future
				fcn(1,1)	function_handle
			end

			L = addlistener(this, 'FutureCompleted', fcn);
			if nargout
				varargout = {L};
			end
		end

		% Chain success callback
		% Inputs:
		%   fcn  - Success callback function or task
		%   arg  - Arguments to pass to callback
		% Returns:
		%   promise - New promise for chaining
		function promise = then (this, fcn, arg)
			arguments
				this(1,:)	async.core.future
				fcn(1,1)
			end

			arguments (Repeating)
				arg
			end

			if nargin == 2 && isa(fcn, 'async.core.task')
				fcn = @(~)fcn;
			elseif ~isempty(arg)
				fcn = @(result)fcn(result, arg{:});
			end

			promise = async.promise.empty;
			for i=1:length(this)
				promise(i) = async.promise(this(i), true, fcn);
			end
		end

		% Chain error callback
		% Inputs:
		%   fcn  - Error callback function or task
		%   arg  - Arguments to pass to callback
		% Returns:
		%   promise - New promise for chaining
		function promise = catcherr (this, fcn, arg)
			arguments
				this(1,:)	async.core.future
				fcn(1,1)
			end

			arguments (Repeating)
				arg
			end

			if nargin == 2 && isa(fcn, 'async.core.task')
				fcn = @(~)fcn;
			elseif ~isempty(arg)
				fcn = @(result)fcn(result, arg{:});
			end

			promise = async.promise.empty;
			for i=1:length(this)
				promise(i) = async.promise(this(i), false, fcn);
			end
		end

		% Cancel future execution
		% Cancels all valid futures that are not yet complete
		function cancel (this)
			arguments
				this(1,:)	async.core.future
			end

			this = this(isvalid(this));
			this = this([this.State] <= async.state.Running);
			for i=1:length(this)
				cancelPromise(this(i));
			end
		end
	end

	methods (Access = protected, Sealed)
		% Resolve promise with results
		% Inputs:
		%   results - Results to store (optional)
		% Handles task submission and promise chaining
		function resolveFuture (this, results)
			arguments
				this(1,1)	async.core.future
				results		= []
			end

			if isa(results, 'async.core.task')
				schedule(results);
			end
			if isa(results, 'async.core.future')
				if results.State >= async.state.Finished
					completeFutureResults(this, results);
				else
					subscribe(results, @this.completeFutureResults);
				end
			else
				this.Results = results;
				this.State = async.state.Finished;
				notify(this, 'FutureCompleted', async.event('Results', this.Results));
				promiseResolved(this);
			end
		end

		% Reject promise with error
		% Inputs:
		%   err - Error information
		% Sets error state and triggers rejection handling
		function rejectFuture (this, err)
			for i=1:length(this)
				this(i).Error = err;
				this(i).State = async.state.Failed;
				notify(this, 'FutureCompleted', async.event('Error', this.Error));
				promiseRejected(this(i));
			end
		end

		% Handle cancellation
		% Sets cancelled state and triggers rejection
		function cancelFuture (this)
			for i=1:length(this)
				this(i).Error = "cancelled";
				this(i).State = async.state.Cancelled;
				notify(this, 'FutureCompleted', async.event('Error', "cancelled"));
				promiseRejected(this(i));
			end
		end

	end

	methods (Access = private)
		function completeFutureResults (this, promise, ~)
			switch promise.State
				case async.state.Finished
					resolveFuture(this, promise.Results);
				case async.state.Failed
					rejectFuture(this, promise.Error);
				case async.state.Cancelled
					cancelFuture(this);
			end
		end
	end

	% Abstract methods that must be implemented by subclasses
	methods (Access = protected, Abstract)
		% Handle promise cancellation
		cancelPromise (this)

		% Handle successful resolution
		promiseResolved (this)

		% Handle promise rejection/failure
		promiseRejected (this)
	end
end
