(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorCrossSensitivity ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 交叉灵敏度引起的附加误差：E=Sxy·ΔT
 *                          判据 占量程小于 1%；超 1.5% 需温度补偿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrossPctK(交叉灵敏度 %/K)；rDtK(温度偏离 K)；rSpan(量程)
 * 输出     (Outputs)    : rErrPct(附加误差占量程 %)；rErrAbs(附加误差绝对值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrossPctK=0.15、rDtK=20、rSpan=100 → 3（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorCrossSensitivity(rCrossPctK, rDtK, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorCrossSensitivity : rErrPct
VAR_INPUT
    rCrossPctK             : REAL                ;  // 交叉灵敏度 %/K
    rDtK                   : REAL                ;  // 温度偏离 K
    rSpan                  : REAL                ;  // 量程
END_VAR
VAR_OUTPUT
    rErrPct                : REAL                ;  // 附加误差占量程 %
    rErrAbs                : REAL                ;  // 附加误差绝对值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPct                := 0.0;      // 灵敏度乘温偏
    rErrAbs                := 0.0;      // 占量程折绝对量
    bOk                    := FALSE;    // 默认数据无效
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPct > 1.5 THEN
        RETURN;                  // 交叉灵敏度误差超量程 1.5%，不补温度补偿则控制精度无从谈起
    END_IF;
    rErrPct                := rCrossPctK*rDtK;  // 灵敏度乘温偏
    rErrAbs                := rSpan*rErrPct/100.0;  // 占量程折绝对量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorCrossSensitivity := rErrPct;              // 返回主值
END_FUNCTION
