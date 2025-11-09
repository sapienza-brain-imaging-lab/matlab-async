classdef (Abstract) param < handle
	properties (GetAccess = public, SetAccess = immutable)
		Name(1,1)	string {mustBeValidVariableName} = "input"
	end

	properties (GetAccess = public, SetAccess = ?async.node)
		Node		async.node {mustBeScalarOrEmpty}
	end

	properties (GetAccess = public, SetAccess = immutable)
		Role(1,1)	string {mustBeMember(Role, ["input","output"])} = "input"
		Type(1,:)	string
		Size(1,:)	string {mustBeSizeSpec}
	end

	properties (GetAccess = public, SetAccess = private)
		Links(1,:)	async.node.link
	end

	properties (GetAccess = public, SetAccess = private)
		Assigned(1,1)	logical = false
	end

	properties (Access = private)
		value = []
		nodeAssigned = false
	end

	events (ListenAccess = public, NotifyAccess = private)
		ValueAssigned
	end

	methods
		function this = param(role, name, types, sizes)
			arguments
				role(1,1)	string {mustBeMember(role, ["input","output"])}
				name(1,1)   string {mustBeValidVariableName}
				types(1,:)	string = string.empty
				sizes(1,:)  string {mustBeSizeSpec} = string.empty
			end

			this.Role = role;
			this.Name = name;
			this.Type = types;
			this.Size = sizes;
		end

		function v = values (this)
			v = struct;
			for i=1:numel(this)
				v.(this(i).Name) = getValue(this(i));
			end
		end

		function L = link (destination, source)
			arguments
				destination(:,1)	async.node.input
				source(:,1)			async.node.output
			end

			L = async.node.link.empty;
			if isempty(destination) || isempty(source)
				return;
			end

			destNode = [destination.Node];
			srcNode = [source.Node];
			j = find([destNode.State] ~= async.state.Idle);
			if ~isempty(j)
				nodeError(destNode(j(1)), 'You can link a node input property only before scheduling the node.');
			end
			j = find([destination.Assigned]);
			if ~isempty(j)
				nodeError(destNode(j(1)), 'You can not link a node input property which have already been assigned a value.');
			end
			if any(any(dependsOn(srcNode, destNode)))
				log.error('You cannot link a node to a source which is linked to it.');
			end

			for i=1:length(destination)
				dest = destination(i);
				for j=1:length(source)
					L(j,i) = async.node.link(source(j), dest);
					dest.Links(end+1) = L(j,i);
					source(j).Links(end+1) = L(j,i);
				end
				linkAssigned(dest);
			end
		end

		function that = unique (this)
			[~,j] = unique(string([this.Name]));
			that = this(j);
		end

		function T = table (this)
			T = table([this.Name]', [this.Role]', {this.Type}', {this.Size}', 'VariableNames', {'Name', 'Role', 'Type', 'Size'});
		end

		function disp (this)
			disp(table(this));
		end
	end

	methods (Access = protected, Sealed)
		function value = getValue (this)
			if ~this.Assigned
				nodeError(this.Node, "Value of %s '%s' not assigned yet.", this.Role, this.Name);
			end
			if this.nodeAssigned
				value = this.Node.Results.(this.Name);
			else
				value = this.value;
			end
		end

		function setValue (this, value)
			value = validateType(this, value);
			this.value = validateSize(this, value);
			this.Assigned = true;
			fireValueAssigned(this);
		end
	end

	methods (Access = ?async.node, Sealed)
		function valueAssignedByNode (this)
			if ~isempty(this)
				[this.nodeAssigned] = deal(true);
				[this.Assigned] = deal(true);
			end
		end

		function fireValueAssigned (this)
			for i=1:length(this)
				notify(this(i), 'ValueAssigned', async.event('Param', this(i)));
			end
		end
	end

	methods (Access = private)
		function value = validateType (this, value)
			if isempty(this.Type), return; end
			for i=1:length(this.Type)
				switch this.Type(i)
					case 'file'
						if all(isfile(value))
							value = string(value);
							return;
						end
					case 'folder'
						if all(isfolder(value))
							value = string(value);
							return;
						end
					case 'string'
						if isstring(value) || ischar(value) || iscellstr(value)
							value = string(value);
							return;
						end
					otherwise
						if isa(value, this.Type(i))
							return;
						end
				end
			end
			nodeError(this.Node, "Invalid data type for %s '%s'.", this.Role, this.Name);
		end

		function value = validateSize (this, value)
			if isempty(this.Size), return; end
			for i=1:length(this.Size)
				switch this.Size(i)
					case 'empty'
						flag = isempty(value);
					case 'scalar'
						flag = isscalar(value);
					case 'vector'
						flag = isvector(value);
					case 'matrix'
						flag = ismatrix(value);
				end
				if flag
					return;
				end
			end
			nodeError(this.Node, "Invalid size for %s '%s'.", this.Role, this.Name);
		end
	end
end

function sizes = mustBeSizeSpec (sizes)
	arguments
		sizes(1,:)      string {mustBeMember(sizes, ["empty","scalar","vector","matrix"])}
	end
end

