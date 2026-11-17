export const obstacle={x:310,y:130,w:100,h:155};
export function move(p,dx,dy){const next={x:Math.max(18,Math.min(702,p.x+dx)),y:Math.max(18,Math.min(402,p.y+dy))};if(next.x+14>obstacle.x&&next.x-14<obstacle.x+obstacle.w&&next.y+14>obstacle.y&&next.y-14<obstacle.y+obstacle.h)return p;return next;}
