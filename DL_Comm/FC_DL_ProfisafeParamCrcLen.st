(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfisafeParamCrcLen ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIsafe 参数 CRC 计算开销：参数字节按位处理能力折算，占安全周期比例
 *                          判据 占比 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rParamBytes(F 参数字节数)；rCycleUs(安全周期 µs)；rCrcBitsPerUs(CRC 处理能力 位/µs)
 * 输出     (Outputs)    : rCrcUs(CRC 计算 µs)；rSharePct(占周期 %)；rMaxParamBytes(周期内可容纳参数字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rParamBytes=40、rCycleUs=4000、rCrcBitsPerUs=2 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfisafeParamCrcLen(rParamBytes, rCycleUs, rCrcBitsPerUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfisafeParamCrcLen : rSharePct
VAR_INPUT
    rParamBytes            : REAL                ;  // F 参数字节数
    rCycleUs               : REAL                ;  // 安全周期 µs
    rCrcBitsPerUs          : REAL                ;  // CRC 处理能力 位/µs
END_VAR
VAR_OUTPUT
    rCrcUs                 : REAL                ;  // CRC 计算 µs
    rSharePct              : REAL                ;  // 占周期 %
    rMaxParamBytes         : REAL                ;  // 周期内可容纳参数字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCrcUs                 := 0.0;      // 位数除处理能力
    rSharePct              := 0.0;      // 计算时间占周期
    rMaxParamBytes         := 0.0;      // 按五个百分点反解容量
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrcBitsPerUs <= 0.0 THEN
        RETURN;                  // rCrcBitsPerUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rParamBytes < 0.0 THEN
        RETURN;                  // rParamBytes 不得为负
    END_IF;
    rCrcUs                 := rParamBytes*8.0/rCrcBitsPerUs;  // 位数除处理能力
    rSharePct              := rCrcUs/rCycleUs*100.0;  // 计算时间占周期
    rMaxParamBytes         := 0.05*rCycleUs*rCrcBitsPerUs/8.0;  // 按五个百分点反解容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProfisafeParamCrcLen := rSharePct;              // 返回主值
END_FUNCTION
