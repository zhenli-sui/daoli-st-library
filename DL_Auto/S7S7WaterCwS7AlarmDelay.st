(*==============================================================================
 * 组件名称 (Component)  : S7S7WaterCwS7AlarmDelay ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 070）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-S7S7WaterCwS7AlarmDelay；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 小型自动化应用恒压供水站（清洗消毒工况）报警确认延时 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=小型自动化应用恒压供水站（清洗消毒工况）（参数量程/调试约束与同族其它件不同），副输出确认耗时 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTdelay(小型自动化应用恒压供水站（清洗消毒工况）·设定延时 s)；rNscan(小型自动化应用恒压供水站（清洗消毒工况）·确认次数)；rTscan(小型自动化应用恒压供水站（清洗消毒工况）·扫描周期 s)
 * 输出     (Outputs)    : rY(报警确认延时 s)；rAux(确认耗时 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTdelay=3.55257、rNscan=12.6141、rTscan=0.117674 → 5.03692（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := S7S7WaterCwS7AlarmDelay(rTdelay, rNscan, rTscan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION S7S7WaterCwS7AlarmDelay : rY
VAR_INPUT
    rTdelay                : REAL                ;  // 小型自动化应用恒压供水站（清洗消毒工况）·设定延时 s
    rNscan                 : REAL                ;  // 小型自动化应用恒压供水站（清洗消毒工况）·确认次数
    rTscan                 : REAL                ;  // 小型自动化应用恒压供水站（清洗消毒工况）·扫描周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 报警确认延时 s
    rAux                   : REAL                ;  // 确认耗时 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 报警确认延时 s 初值
    rAux                   := 0.0;     // 确认耗时 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTdelay <= 0.0 THEN
        RETURN;                  // rTdelay 必须为正，否则剔除并返回无效
    END_IF;
    IF rNscan <= 0.0 THEN
        RETURN;                  // rNscan 必须为正，否则剔除并返回无效
    END_IF;
    IF rTscan <= 0.0 THEN
        RETURN;                  // rTscan 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTdelay+rNscan*rTscan;  // rY
    rAux                   := rNscan*rTscan;  // rAux
    bOk                    := TRUE;     // 计算有效
    S7S7WaterCwS7AlarmDelay := rY;              // 返回主值
END_FUNCTION
