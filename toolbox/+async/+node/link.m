classdef (Sealed) link
	properties (GetAccess = public, SetAccess = immutable)
		Source			async.node.output
		Destination		async.node.input
	end

	methods (Access = ?async.node.param)
		function this = link (source, destination)
			arguments
				source(1,1)			async.node.output
				destination(1,1)	async.node.input
			end

			this.Source = source;
			this.Destination = destination;
		end
	end

	methods
		function node = sourceNodes (this)
			if isempty(this)
				node = async.node.empty;
			else
				sources = [this.Source];
				node = unique([sources.Node]);
			end
		end

		function node = destNodes (this)
			if isempty(this)
				node = async.node.empty;
			else
				dest = [this.Destination];
				node = unique([dest.Node]);
			end
		end

		function T = table (this)
			if isempty(this)
				Node = string.empty;
				Property = string.empty;
			else
				property = [this.Source];
				node = [property.Node];
				Node = [node.Name]';
				Property = [property.Name]';
			end
			Source = table(Node, Property); %#ok<PROP>

			if ~isempty(this)
				property = [this.Destination];
				node = [property.Node];
				Node = [node.Name]';
				Property = [property.Name]';
			end
			Destination = table(Node, Property); %#ok<PROP>

			T = table(Source, Destination); %#ok<PROP>
		end

		function disp (this)
			disp(table(this));
		end
	end
end