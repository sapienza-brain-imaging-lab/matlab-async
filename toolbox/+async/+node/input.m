classdef input < async.node.param
	properties (GetAccess = public, SetAccess = public, Dependent)
		Value
	end

	methods
		function this = input(varargin)
			this = this@async.node.param("input", varargin{:});
		end

		function value = get.Value (this)
			value = getValue(this);
		end

		function set.Value (this, value)
			if isempty(this.Node) || this.Node.State > async.state.Waiting
				nodeError(this.Node, 'You can define inputs only before running nodes.');
			end
			if ~isempty(this.Links)
				nodeError(this.Node, "Input '%s' of node '%s' can not be directly assigned a value because it's linked.", this.Name, this.Node.Name);
			end
			setValue(this, value);
			inputAssigned(this.Node);
		end
	end

	methods (Access = ?async.node.param)
		function linkAssigned (this)
			sources = [this.Links.Source];
			if all([sources.Assigned])
				values = {sources.Value};
				setValue(this, cat(1, values{:}));
				inputAssigned(this.Node);
			end
		end
	end
end