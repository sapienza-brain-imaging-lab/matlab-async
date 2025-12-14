classdef logger < log.logger
	properties (GetAccess = private, SetAccess = immutable)
		name			string
		sendQueue		parallel.pool.DataQueue
	end

	methods (Access = ?async.pool)
		function this = logger (name, sendQueue)
			this.name = name;
			if nargin > 1
				this.sendQueue = sendQueue;
			end
			this.ConsoleOutput = false;
			async.logger.setCurrent(this);
		end
	end

	methods (Access = protected)
		function process (this, msg, filtered)
			if isempty(this.sendQueue)
				if filtered
					print(this, log.message(msg.Message, Level=msg.Level, Source=this.name));
				end
			else
				send(this.sendQueue, log.message(msg.Message, Level=msg.Level, Source=this.name));
			end
		end
	end
end