function [fig, component] = makeFigure (fig, name, component)
	arguments
		fig			matlab.ui.Figure {mustBeScalarOrEmpty}
		name(1,1)	string
		component	function_handle
	end

	if ~isempty(fig) && isvalid(fig)
		component = getappdata(fig, 'MainComponent');
		return;
	end
	fig = figure(Name=name, NumberTitle=false);
	grid = uigridlayout(fig, ColumnWidth={'1x'}, RowHeight={'1x'});
	component = component(grid);
	setappdata(fig, 'MainComponent', component);
end