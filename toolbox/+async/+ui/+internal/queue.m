classdef queue < handle
	properties (Access = public, AbortSet, SetObservable, Dependent)
		Queue			async.core.queue {mustBeScalarOrEmpty}
	end

	properties (Access = private, Transient, NonCopyable)
		prQueue			async.core.queue = async.queue.empty
		listeners		event.listener
	end

	methods
		function queue = get.Queue (this)
			queue = this.prQueue;
		end

		function set.Queue (this, queue)
			if ~isempty(queue) && ~isvalid(queue)
				queue(:) = [];
			end
			if isempty(queue) && ~isempty(this.prQueue)
				this.listeners(:) = [];
				onQueueCleared(this, queue);
			end
			this.prQueue = queue;
			if ~isempty(this.prQueue)
				this.listeners = onQueueSet(this, queue);
				this.listeners = [this.listeners(:);
					listener(queue, 'ObjectBeingDestroyed', @this.onQueueDeleted)];
			end
		end
	end

	methods (Access = protected, Abstract)
		onQueueCleared (this, task)
		listener = onQueueSet (this, task)
	end

	methods (Access = private)
		function onQueueDeleted (this, ~, ~)
			this.Queue = async.queue.empty;
		end
	end
end