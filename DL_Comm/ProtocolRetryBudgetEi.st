(*==============================================================================
 * 组件名称 (Component)  : ProtocolRetryBudgetEi ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R239·MIXED 序号 087）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ProtocolRetryBudgetEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·协议栈在剩余时间内的重发次数预算：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出单次重发占用 ms用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTto(EtherNet/IP·单帧超时 ms)；rTleft(EtherNet/IP·剩余可用时间 ms)；rTgap(EtherNet/IP·重发间隔 ms)
 * 输出     (Outputs)    : rY(可重发次数)；rAux(单次重发占用 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTto=576.906、rTleft=1760.3、rTgap=59.1966 → 1.86038（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ProtocolRetryBudgetEi(rTto, rTleft, rTgap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ProtocolRetryBudgetEi : rY
VAR_INPUT
    rTto                   : REAL                ;  // EtherNet/IP·单帧超时 ms
    rTleft                 : REAL                ;  // EtherNet/IP·剩余可用时间 ms
    rTgap                  : REAL                ;  // EtherNet/IP·重发间隔 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 可重发次数
    rAux                   : REAL                ;  // 单次重发占用 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 可重发次数 初值
    rAux                   := 0.0;     // 单次重发占用 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTto <= 0.0 THEN
        RETURN;                  // rTto 必须为正，否则剔除并返回无效
    END_IF;
    IF rTleft <= 0.0 THEN
        RETURN;                  // rTleft 必须为正，否则剔除并返回无效
    END_IF;
    IF rTgap <= 0.0 THEN
        RETURN;                  // rTgap 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := MAX(0.0, (rTleft - rTto)/(rTto + rTgap));  // rY
    rAux                   := rTto + rTgap;  // rAux
    bOk                    := TRUE;     // 计算有效
    ProtocolRetryBudgetEi  := rY;              // 返回主值
END_FUNCTION
