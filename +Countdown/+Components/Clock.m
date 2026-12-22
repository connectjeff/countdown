classdef Clock
    % Compact analogue face with a hand that sweeps through 30 seconds.
    methods (Static)
        function hand=create(parent)
            ax=uiaxes(parent); ax.XLim=[-1.2 1.2]; ax.YLim=[-1.2 1.2];
            ax.XTick=[]; ax.YTick=[]; ax.Box='off'; ax.Color=[0.035 0.12 0.36];
            ax.XColor=ax.Color; ax.YColor=ax.Color; ax.DataAspectRatio=[1 1 1];
            ax.Toolbar.Visible='off'; hold(ax,'on');
            theta=linspace(0,2*pi,181);
            plot(ax,cos(theta),sin(theta),'Color',[1 0.80 0.34],'LineWidth',2);
            for k=0:11
                a=2*pi*k/12; plot(ax,[0.82 0.96]*sin(a),[0.82 0.96]*cos(a), ...
                    'Color',[1 1 1],'LineWidth',1.2);
            end
            hand=plot(ax,[0 0],[0 0.75],'Color',[1 0.80 0.34],'LineWidth',2.5);
            hold(ax,'off');
        end
        function update(hand,seconds)
            if isempty(hand) || ~isgraphics(hand); return; end
            angle=2*pi*(30-max(0,min(30,seconds)))/30;
            hand.XData=[0 0.75*sin(angle)]; hand.YData=[0 0.75*cos(angle)];
        end
    end
end
