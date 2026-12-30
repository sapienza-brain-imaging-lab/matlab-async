classdef state < matlab.ui.componentcontainer.ComponentContainer
	properties (Access = public, AbortSet, SetObservable)
		State			async.state = async.state.Idle
	end

	properties (Access = private, Transient, NonCopyable)
		queue			async.queue
		image			matlab.ui.control.Image
		listeners		event.listener
	end

	events (ListenAccess = public, NotifyAccess = private)
		TaskSelected
	end

	methods (Access = protected)
		function setup (this)
			grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x'}, RowHeight={'1x'});
			this.image = uiimage(this.State, grid);
			async.ui.internal.syncBackgroundColor([this, grid, this.image]);
		end

		function update (this)
			this.image.ImageSource = icon(this.State);
		end
	end
end
