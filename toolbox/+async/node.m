classdef node < async.core.task
	%NODE Summary of this class goes here
	%   Detailed explanation goes here

	properties (GetAccess = public, SetAccess = immutable)
		Type(1,1)			string
		Inputs(:,1)			async.node.input
		Outputs(:,1)		async.node.output
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		InputLinks(1,:)		async.node.link
		OutputLinks(1,:)	async.node.link
	end

	methods
		function this = node (name, fcn, options)
			arguments
				name(1,1)		string {mustBeNonzeroLengthText}
				fcn(1,1)		function_handle
				options.Inputs(:,1)					async.node.input = async.node.input.empty
				options.Outputs(:,1)				async.node.output = async.node.output.empty
				options.AllowProcesses(1,1)	logical = true
				options.AllowThreads(1,1)		logical = false
			end

			this = this@async.core.task( ...
				AllowProcesses=options.AllowProcesses, ...
				AllowThreads=options.AllowThreads);
			if contains(class(this), '.')
				this.Type = extractAfter(class(this), '.');
			else
				this.Type = class(this);
			end
			this.Name = name;
			if ~isempty(options.Inputs)
				this.Inputs = unique(options.Inputs);
				[this.Inputs.Node] = deal(this);
			end
			if ~isempty(options.Outputs)
				this.Outputs = unique(options.Outputs);
				[this.Outputs.Node] = deal(this);
			end

			this.taskFunction = @runNode;
			this.taskArguments = {fcn, struct, async.node.outputs(this.Outputs)};
			if isempty(this.Inputs)
				enable(this);
			else
				disable(this);
			end
		end

		function L = get.InputLinks (this)
			L = [async.node.link.empty, this.Inputs.Links];
		end

		function L = get.OutputLinks (this)
			L = [async.node.link.empty, this.Outputs.Links];
		end
	end

	methods (Access = public, Sealed)
		function I = getInput (this, name)
			arguments
				this(:,1)	async.node
				name(1,:)	string
			end

			I = findParam(this, "input", name);
		end

		function O = getOutput (this, name)
			arguments
				this(:,1)	async.node
				name(1,:)	string
			end

			O = findParam(this, "output", name);
		end

		function f = dependsOn (this, other)
			arguments
				this(1,:)	async.node
				other(:,1)	async.node
			end

			f = false(length(other), length(this));
			for i=1:length(this)
				for j=1:length(other)
					f(j,i) = nodeDependsOn(this(i), other(j));
				end
			end
		end

		function L = link (destination, input, source, output)
			arguments
				destination(1,:)    async.node
				input(1,:)          string
				source(1,:)         async.node
				output(1,:)			string
			end

			I = getInput(destination, input);
			O = getOutput(source, output);
			L = link(I, O);
		end

		function setInput (this, name, value)
			arguments
				this(1,1)	async.node
				name(1,1)	string
				value
			end

			I = getInput(this, name);
			I.Value = value;
		end
	end

	methods (Access = ?async.node.param)
		function nodeError (this, varargin)
			if isempty(this)
				log.error(varargin{:});
			else
				err = MException('node:error', varargin{:});
				this.Log(end+1) = log.message(err.message, Source=this.Name, Level="Error");
				rejectFuture(this, err);
				throw(err);
			end
		end
	end

	methods (Access = ?async.node.input)
		function inputAssigned (this)
			if all([this.Inputs.Assigned])
				this.taskArguments{2} = values(this.Inputs);
				enable(this);
			end
		end
	end

	methods (Access = private)
		function P = findParam (this, role, name)
			P = cell(size(this));
			for i=1:length(this)
				if role == "input"
					params = this(i).Inputs;
				else
					params = this(i).Outputs;
				end
				[ex,idx] = ismember(name, string([params.Name]));
				if ~all(ex)
					nodeError(this(i), "Node '%s' has no %s '%s'.", this(i).Name, role, name(find(~ex,1)));
				end
				P{i} = params(idx)';
			end
			P = cat(1, P{:});
		end

		function f = nodeDependsOn (this, other)
			n = sourceNodes(this.InputLinks);
			while ~isempty(n)
				if any(ismember(n, other))
					f = true;
					return;
				end
				n = sourceNodes([n.InputLinks]);
			end
			f = false;
		end

	end

	methods (Access = protected, Sealed)
		function resolveTask (this, results)
			valueAssignedByNode(this.Outputs);
			resolveTask@async.core.task(this, results);
			fireValueAssigned(this.Outputs);
			assignLinks(this.Outputs);
		end
	end
end

function results = runNode (nodeFcn, inputs, outputs, channel)
	nodeFcn(inputs, outputs, channel);
	results = values(outputs);
end
