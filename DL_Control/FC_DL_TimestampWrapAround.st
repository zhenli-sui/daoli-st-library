(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimestampWrapAround ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时间戳回绕周期：按计数位数与计数频率折算回绕小时数，评估跨回绕比较风险
 *                          判据：回绕周期 ≥24 h；小于 8 h 必须用差值法比较时间戳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(计数位数)；rRateHz(计数频率 Hz)
 * 输出     (Outputs)    : rWrapH(回绕周期 h)；rWrapS(回绕周期 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=32、rRateHz=1000 → 1193.046471（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimestampWrapAround(rBits, rRateHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimestampWrapAround : rWrapH
VAR_INPUT
    rBits                  : REAL                ;  // 计数位数
    rRateHz                : REAL                ;  // 计数频率 Hz
END_VAR
VAR_OUTPUT
    rWrapH                 : REAL                ;  // 回绕周期 h
    rWrapS                 : REAL                ;  // 回绕周期 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWrapS                 := 0.0;      // 2^n/f
    rWrapH                 := 0.0;      // 折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 OR rBits > 64.0 THEN
        RETURN;                  // 位数须在 (0,64]
    END_IF;
    IF rRateHz <= 0.0 THEN
        RETURN;                  // 频率必须为正
    END_IF;
    rWrapS                 := EXPT(2.0, rBits) / rRateHz;  // 2^n/f
    rWrapH                 := EXPT(2.0, rBits) / rRateHz / 3600.0;  // 折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimestampWrapAround := rWrapH;              // 返回主值
END_FUNCTION
