(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLineStarveBlocked
 * 类型 (Type)           : FB（有内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（饥饱传播）
 * 功能 (Function)       : 虚拟产线中间工位的饥饿/阻塞状态判定与传播。上游无料判饥饿、
 *                         下游无位判阻塞，两者都只是「等待」，不消耗加工能力；但饥饿
 *                         与阻塞的改进方向完全相反（前者补物流、后者扩缓存），必须分开
 *                         输出。任一等待状态须保持 tHold 才成立，避免件间间隙误判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生产系统建模与仿真》阻塞/饥饿
 *                         定义与 VDI 3633 状态分类；保持判据为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准块。
 * 接口约定 (Contract)   : bUpAvail=上游有可加工件；bDnFree=下游有空位；均为电平。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bUpAvail : BOOL ｜ 上游有料
// [IN   ] bDnFree  : BOOL ｜ 下游有位
// [IN   ] bBusy    : BOOL ｜ 本工位加工中
// [IN   ] tHold    : TIME ｜ 状态保持时间
// [IN   ] bReset   : BOOL ｜ 复位
// [OUT  ] nState   : INT  ｜ 0 待机 1 加工 2 饥饿 3 阻塞 4 双缺（上无料下有堵）
// [OUT  ] bStarved : BOOL ｜ 饥饿确认
// [OUT  ] bBlocked : BOOL ｜ 阻塞确认
// [OUT  ] tWait     : TIME ｜ 当前等待累计（饥饿或阻塞）
// 扫描周期 / scan:  50 ms 周期
// 运行环境 / env:   IEC 61131-3 标准 ST；双缺优先于单侧缺，便于定位物流断点
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLineStarveBlocked
VAR_INPUT
    bUpAvail : BOOL;   // 上游有料 / Upstream available
    bDnFree  : BOOL;   // 下游有位 / Downstream free
    bBusy    : BOOL;   // 加工中 / Busy
    tHold    : TIME;   // 保持 [s] / Hold time [s]
    bReset   : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    nState   : INT;    // 状态 / State
    bStarved : BOOL;   // 饥饿 / Starved
    bBlocked : BOOL;   // 阻塞 / Blocked
    tWait    : TIME;   // 等待时长 / Waiting time
END_VAR
VAR
    tonStar  : TON;
    tonBlock : TON;
    tonWait  : TON;
    bWaitAct : BOOL;
END_VAR

// 段 1｜复位
IF bReset THEN
    nState := 0;
    bStarved := FALSE;
    bBlocked := FALSE;
    tWait := T#0S;
    tonStar(IN := FALSE, PT := tHold);
    tonBlock(IN := FALSE, PT := tHold);
    tonWait(IN := FALSE, PT := tHold);
    RETURN;
END_IF;

// 段 2｜定时器每周期无条件刷新
tonStar(IN := (NOT bUpAvail) AND bDnFree AND NOT bBusy, PT := tHold);
tonBlock(IN := bUpAvail AND (NOT bDnFree) AND NOT bBusy, PT := tHold);
bWaitAct := (NOT bBusy) AND ((NOT bUpAvail) OR (NOT bDnFree));
tonWait(IN := bWaitAct, PT := T#24H);
tWait := tonWait.ET;

// 段 3｜确认位先落定，状态判定只读本周期值（避免用上一周期残留）
bStarved := tonStar.Q;
bBlocked := tonBlock.Q;

// 段 4｜状态判定（加工中优先，其次双缺，再单侧）
IF bBusy THEN
    nState := 1;
ELSIF (NOT bUpAvail) AND (NOT bDnFree) THEN
    nState := 4;                       // 两头都不通：物流断点，非本工位问题
ELSIF bStarved THEN
    nState := 2;
ELSIF bBlocked THEN
    nState := 3;
ELSE
    nState := 0;
END_IF;

END_FUNCTION_BLOCK
