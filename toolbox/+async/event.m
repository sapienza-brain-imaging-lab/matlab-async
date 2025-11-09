% EVENT Event Class with dynamic properties
%
%   The ASYNC.EVENT class provides dynamic event data handling with
%   extensible property support.
%
%   This class extends MATLAB's EventData class and supports dynamic properties,
%   allowing flexible event data storage. 
%
%   Examples:
%     % Create event with task and timestamp
%     evt = async.event('Task', task, 'Time', datetime);
%
%     % Create completion event with results
%     evt = async.event('Task', task, ...
%                       'Data', results, ...
%                       'Time', datetime, ...
%                       'Status', 'completed');
%
%   See also:
%     EVENT.EVENTDATA, DYNAMICPROPS

classdef event < event.EventData & dynamicprops
    methods (Access = public)
        function this = event (property, value)
            arguments (Repeating)
                property(1,1)	string {mustBeValidVariableName}
                value
            end

            for i=1:length(property)
                addprop(this, property{i});
                this.(property{i}) = value{i};
            end
        end
    end
end
