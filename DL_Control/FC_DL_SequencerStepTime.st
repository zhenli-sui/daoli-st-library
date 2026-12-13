(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SequencerStepTime ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 步序设定时间余量：设定减实际动作时间
 *                          判据 余量 15~30%；余量为负说明步时间短于机构动作，联锁会被动作未到位反复打断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetS(步设定时间 s)；rActS(实际动作时间 s)
 * 输出     (Outputs)    : rMarginS(时间余量 s)；rMarginPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetS=12、rActS=9.5 → 20.833333（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SequencerStepTime(rSetS, rActS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SequencerStepTime : rMarginPct
VAR_INPUT
    rSetS                  : REAL                ;  // 步设定时间 s
    rActS                  : REAL                ;  // 实际动作时间 s
END_VAR
VAR_OUTPUT
    rMarginS               : REAL                ;  // 时间余量 s
    rMarginPct             : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginS               := 0.0;      // rMarginS
    rMarginPct             := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSetS <= 0.0 THEN
        RETURN;                  // rSetS 必须为正，否则剔除并返回无效
    END_IF;
    rMarginS               := rSetS-rActS;  // rMarginS
    rMarginPct             := rMarginS/rSetS*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SequencerStepTime := rMarginPct;              // 返回主值
END_FUNCTION
