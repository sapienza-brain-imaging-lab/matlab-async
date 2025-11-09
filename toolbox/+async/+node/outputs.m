classdef outputs < matlab.mixin.indexing.RedefinesDot
	properties (GetAccess = private, SetAccess = immutable)
		params(1,:)		async.node.output
	end

	methods
		function this = outputs (params)
			arguments
				params(1,:)		async.node.output
			end

			for i=1:length(params)
				this.params(i) = async.node.output(params(i).Name, params(i).Type, params(i).Size);
			end
		end

		function v = values (this)
			arguments
				this(1,1)	async.node.outputs
			end

			v = values(this.params);
		end
	end

	methods (Access = protected)
		function varargout = dotReference (this, indexOp)
			P = getOutput(this, indexOp(1).Name);
			if length(indexOp) > 1
				if length(P) > 1
					log.error("Intermediate dot '.' indexing produced a comma-separated list with %d values, but it must produce a single value when followed by subsequent indexing operations.", length(P));
				end
				[varargout{1:nargout}] = P(1).Value.(indexOp(2:end));
			else
				[varargout{1:nargout}] = P.Value;
			end
		end

		function this = dotAssign(this, indexOp, varargin)
			P = getOutput(this, indexOp(1).Name);
			if length(indexOp) > 1
				if length(P) > 1
					log.error("Intermediate dot '.' indexing produced a comma-separated list with %d values, but it must produce a single value when followed by subsequent indexing operations.", length(P));
				end
				for i=1:length(P)
					value = P(i).Value;
					value.(indexOp(2:end)) = varargin{i};
					P(i).Value = value;
				end
			else
				for i=1:length(P)
					P(i).Value = varargin{i};
				end
			end
		end

		function n = dotListLength(this, indexOp, indexContext)
			if numel(indexOp) <= 1
				n = 1;
			else
				containedObj = this.(indexOp(1));
				n = listLength(containedObj, indexOp(2:end), indexContext);
			end
		end
	end

	methods (Access = private)
		function P = getOutput (this, name)
			arguments
				this(1,1)	async.node.outputs
				name(1,:)	string
			end

			[ex,idx] = ismember(name, string([this.params.Name]));
			if ~all(ex)
				log.error("No output '%s'.", name(find(~ex,1)));
			end
			P = this.params(idx);
		end
	end
end