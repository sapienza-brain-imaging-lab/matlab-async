classdef NodeTest < matlab.unittest.TestCase
	methods (Test)
		function linkNodeWithoutInputs (this)
			queue = async.queue(AllowProcesses=false);
			queue.Logger.ConsoleOutput = false;
			source = async.node("source", @writeNumbers, Outputs=async.node.output("numbers"));
			result = async.node("result", @average, ...
				Inputs=async.node.input("numbers"), Outputs=async.node.output("mean"));
			link(result, "numbers", source, "numbers");
			schedule([source, result], queue);
			wait(queue);
			this.verifyEqual(getOutput(result, "mean").Value, 2);
		end
	end
end

function writeNumbers (~, outputs, ~)
	outputs.numbers = [1 2 3];
end

function average (inputs, outputs, ~)
	outputs.mean = mean(inputs.numbers);
end
