classdef PromiseTest < matlab.unittest.TestCase
	properties
		queue
		tasks
	end

	methods (TestMethodSetup)
		function createTasks (this)
			this.queue = async.queue(AllowProcesses=false);
			this.queue.Logger.ConsoleOutput = false;
			this.tasks = [async.task(@(varargin)1), async.task(@(varargin)2)];
		end
	end

	methods (Test)
		function thenPassesArguments (this)
			promise = this.tasks(1).then(@plus, 10);
			complete(this);
			this.verifyEqual(promise.Results, 11);
		end

		function errorPassesArguments (this)
			this.tasks = async.task(@fail);
			promise = this.tasks.catcherr(@(~, value)value, 10);
			complete(this);
			this.verifyEqual(promise.Results, 10);
		end

		function allWaitsForEachTask (this)
			promise = async.promise.all(this.tasks);
			complete(this);
			this.verifyEqual(promise.State, async.state.Finished);
			this.verifyEqual(promise.Results, {1, 2});
		end

		function allFailsWithATask (this)
			this.tasks(2) = async.task(@fail);
			promise = async.promise.all(this.tasks);
			complete(this);
			this.verifyEqual(promise.State, async.state.Failed);
		end

		function anyWaitsForTheFirstTask (this)
			promise = async.promise.any(this.tasks);
			complete(this);
			this.verifyEqual(promise.State, async.state.Finished);
			this.verifyTrue(any(promise.Results == [1 2]));
		end
	end

	methods (Access = private)
		function complete (this)
			schedule(this.tasks, this.queue);
			wait(this.queue);
		end
	end
end

function out = fail (varargin) %#ok<STOUT>
	error("failed");
end
