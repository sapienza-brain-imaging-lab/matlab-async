classdef params < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.task
	properties (GetAccess = public, SetAccess = immutable)
		Role(1,1)	string {mustBeMember(Role, ["input","output"])} = "input"
	end

	properties (Access = private, Transient, NonCopyable)
		grid			matlab.ui.container.GridLayout
		paramTable		matlab.ui.control.Table
	end

	methods
		function this = params (role, varargin)
			this = this@matlab.ui.componentcontainer.ComponentContainer(varargin{:});
			this.Role = role;
		end
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x'}, RowHeight={'1x'}, Visible=false);
			this.paramTable = uitable(this.grid, Data=table(string.empty,string.empty, VariableNames=["Name","Value"]), ...
				SelectionType="row");
			addStyle(this.paramTable, uistyle(Interpreter="html"));
			async.ui.internal.syncBackgroundColor([this, this.grid, this.paramTable]);
		end

		function update (~)
		end

		function onTaskCleared (this, ~)
			this.grid.Visible = false;
		end

		function listeners = onTaskSet (this, task)
			if isa(task, 'async.node')
				if this.Role == "input"
					params = task.Inputs;
				else
					params = task.Outputs;
				end
				Name = string([params.Name])';
				Value = arrayfun(@getValueAsText, params);
				this.paramTable.Data = table(Name, Value);
				this.grid.Visible = true;
				listeners = listener(params, 'ValueAssigned', @this.onValueAssigned);
			else
				this.grid.Visible = false;
				listeners = event.listener.empty;
			end
		end
	end

	methods (Access = private)
		function onValueAssigned (this, ~, evt)
			j = find(this.paramTable.Data{:,1} == evt.Param.Name);
			this.paramTable.Data{j,2} = getValueAsText(evt.Param);
		end
	end
end

function str = getValueAsText (param)
	if param.Assigned
		value = param.Value;
		if ischar(value) || iscellstr(value) || isstring(value) || isnumeric(value)
			str = string(jsonencode(value, PrettyPrint=true));
		else
			str = string(evalc("disp(value);"));
		end
	else
		str = "(value not assigned yet)";
	end
end