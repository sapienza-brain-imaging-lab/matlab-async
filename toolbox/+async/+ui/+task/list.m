classdef list < async.ui.internal.tasklist
	properties (Access = public, Dependent)
		Tasks(:,1)		async.core.task = async.task.empty
	end

	methods
		function tasks = get.Tasks (this)
			tasks = this.tasks;
		end

		function set.Tasks (this, tasks)
			this.tasks = tasks;
		end

		function addTasks (this, task)
			arguments
				this(1,1)	async.ui.task.list
				task(:,1)	async.core.task
			end

			addTask(this, task);
		end

		function removeTasks (this, task)
			arguments
				this(1,1)	async.ui.task.list
				task(:,1)	async.core.task
			end

			removeTask(this, task);
		end
	end
end