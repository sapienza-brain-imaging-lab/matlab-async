classdef logger < log.logger
	properties (GetAccess = private, SetAccess = immutable)
		name			string
		sendQueue		parallel.pool.DataQueue
	end

	methods (Access = ?async.core.task)
		function this = logger (name, sendQueue)
			this.name = name;
			this.sendQueue = sendQueue;
			this.ConsoleOutput = false;
			async.logger.setCurrent(this);
		end
	end

	methods (Access = protected)
		function process (this, msg, ~)
			send(this.sendQueue, log.message(msg.Message, Level=msg.Level, Source=this.name));
		end
	end
end