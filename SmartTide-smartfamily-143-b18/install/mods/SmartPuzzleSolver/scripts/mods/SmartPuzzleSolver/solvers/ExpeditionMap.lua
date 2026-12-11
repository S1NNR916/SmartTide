-- Native expedition map is a waypoint toggle, not a puzzle with a correct answer.
-- Do not select/unselect user waypoints autonomously.
return function() return {plan=function() return 0,0,false,"MANUAL_NAVIGATION" end} end
