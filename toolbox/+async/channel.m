%% CHANNEL Communication channel for an async process

classdef channel < handle
	properties (GetAccess = private, SetAccess = immutable)
		name			string
		async			logical
		receiveQueue	parallel.pool.PollableDataQueue
		sendQueue		parallel.pool.DataQueue
	end

	methods (Access = ?async.core.task)
		function this = channel (name, async, sendQueue)
			this.name = name;
			this.async = async;
			this.sendQueue = sendQueue;
			this.receiveQueue = parallel.pool.PollableDataQueue;
			send(this.sendQueue, this.receiveQueue);
		end
	end

	methods (Access = public)
		function send (this, data)
			arguments
				this(1,1)	async.channel
				data
			end

			send(this.sendQueue, data);
		end

		function [data, flag] = poll (this, timeout)
			arguments
				this(1,1)		async.channel
				timeout(1,1)	double {mustBeFinite, mustBeNonnegative} = 0
			end

			if timeout > 0 && this.async
				[data, flag] = poll(this.receiveQueue, timeout);
			else
				[data, flag] = poll(this.receiveQueue);
			end
		end
	end
end
