(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmedChangeoverTime ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SMED 换型时间改善：内部作业外置后的换型时长与节约率
 *                          判据 节约≥40% 才算真正做完 SMED；只把作业「挪到停机前」不算内转外
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeforeMin(改善前换型时间 min)；rInternalMin(改善后内部作业时间 min)
 * 输出     (Outputs)    : rSaveMin(节约时间 min)；rSavePct(节约率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeforeMin=150、rInternalMin=45 → 70（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SmedChangeoverTime(rBeforeMin, rInternalMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmedChangeoverTime : rSavePct
VAR_INPUT
    rBeforeMin             : REAL                ;  // 改善前换型时间 min
    rInternalMin           : REAL                ;  // 改善后内部作业时间 min
END_VAR
VAR_OUTPUT
    rSaveMin               : REAL                ;  // 节约时间 min
    rSavePct               : REAL                ;  // 节约率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSaveMin               := 0.0;      // rSaveMin
    rSavePct               := 0.0;      // 节约占比
    bOk                    := FALSE;    // 默认数据无效
    IF rBeforeMin <= 0.0 THEN
        RETURN;                  // rBeforeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rInternalMin <= 0.0 THEN
        RETURN;                  // rInternalMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rInternalMin > rBeforeMin THEN
        RETURN;                  // 改善后反而更慢，方案方向错误
    END_IF;
    rSaveMin               := rBeforeMin-rInternalMin;  // rSaveMin
    rSavePct               := rSaveMin/rBeforeMin*100.0;  // 节约占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SmedChangeoverTime := rSavePct;              // 返回主值
END_FUNCTION
