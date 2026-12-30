classdef MonitorTest < matlab.unittest.TestCase
	properties
		file
		queue
	end

	methods (TestMethodSetup)
		function createQueue (this)
			fixture = this.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
			this.file = fullfile(fixture.Folder, "events.jsonl");
			this.queue = async.queue(NumProcesses=2);
			this.queue.Logger.ConsoleOutput = false;
			async.monitor(this.queue, this.file);
		end
	end

	methods (Test)
		function writesEvents (this)
			schedule([async.task(@(varargin)[]), async.task(@fail)], this.queue);
			wait(this.queue);

			events = readEvents(this);
			this.verifyEqual(lastState(events, 1), "Finished");
			this.verifyEqual(lastState(events, 2), "Failed");
			logs = events(cellfun(@(e)e.type == "log", events));
			this.verifyTrue(any(cellfun(@(e)contains(e.message, "a ""quoted"" è"), logs)));
			this.verifyEqual(string(events{end}.type) + events{end}.state, "queueFailed");
		end
	end

	methods (Access = private)
		function events = readEvents (this)
			lines = readlines(this.file, EmptyLineRule="skip");
			events = arrayfun(@jsondecode, lines, UniformOutput=false);
		end
	end
end

function out = fail (varargin) %#ok<STOUT>
	error("a ""quoted"" è");
end

function state = lastState (events, id)
	events = events(cellfun(@(e)e.type == "task" && e.id == id, events));
	state = string(events{end}.state);
end
