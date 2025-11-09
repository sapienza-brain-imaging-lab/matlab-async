classdef output < async.node.param
	properties (GetAccess = public, SetAccess = {?async.node, ?async.node.outputs}, Dependent)
		Value
	end

	methods
		function this = output(varargin)
			this = this@async.node.param("output", varargin{:});
		end

		function value = get.Value (this)
			value = getValue(this);
		end

		function set.Value (this, value)
			setValue(this, value);
		end
	end

	methods (Access = ?async.node, Sealed)
		function assignLinks (this)
			for i=1:length(this)
				for j=1:length(this(i).Links)
					linkAssigned(this(i).Links(j).Destination);
				end
			end
		end
	end
end