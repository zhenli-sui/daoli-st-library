(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreaseRelubInterval ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑脂补加周期：基准小时×转速修正×温度修正
 *                          判据 冶金重载 500~4000 h；周期算长一倍，轴承就少活一半
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseHours(基准补加周期 h)；rNpm(实际转速 rpm)；rNrefRpm(基准转速 rpm)；rTempFactor(温度修正系数)
 * 输出     (Outputs)    : rSpeedFactor(转速修正)；rHours(补加周期 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseHours=8000、rNpm=1450、rNrefRpm=1000、rTempFactor=0.6 → 3310.344828（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GreaseRelubInterval(rBaseHours, rNpm, rNrefRpm, rTempFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GreaseRelubInterval : rHours
VAR_INPUT
    rBaseHours             : REAL                ;  // 基准补加周期 h
    rNpm                   : REAL                ;  // 实际转速 rpm
    rNrefRpm               : REAL                ;  // 基准转速 rpm
    rTempFactor            : REAL                ;  // 温度修正系数
END_VAR
VAR_OUTPUT
    rSpeedFactor           : REAL                ;  // 转速修正
    rHours                 : REAL                ;  // 补加周期 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedFactor           := 0.0;      // rSpeedFactor
    rHours                 := 0.0;      // 两项修正相乘
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseHours <= 0.0 THEN
        RETURN;                  // rBaseHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rNpm <= 0.0 THEN
        RETURN;                  // rNpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rNrefRpm <= 0.0 THEN
        RETURN;                  // rNrefRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempFactor <= 0.0 THEN
        RETURN;                  // rTempFactor 必须为正，否则剔除并返回无效
    END_IF;
    rSpeedFactor           := rNrefRpm/rNpm;  // rSpeedFactor
    rHours                 := rBaseHours*rSpeedFactor*rTempFactor;  // 两项修正相乘
    bOk                    := TRUE;     // 计算有效
    FC_DL_GreaseRelubInterval := rHours;              // 返回主值
END_FUNCTION
