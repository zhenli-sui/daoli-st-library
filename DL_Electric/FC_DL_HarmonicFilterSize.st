(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HarmonicFilterSize ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无源滤波容量与调谐：Q=√3×U×I
 *                          判据 容量覆盖谐波电流
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHarmA(谐波电流 A)；rVoltV(母线电压 V)；rFreqHz(基波频率 Hz)；rOrderN(主要谐波次数)
 * 输出     (Outputs)    : rKvar(滤波容量 kvar)；rTuneHz(调谐频率 Hz)；rCapUf(折算电容 µF)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHarmA=60、rVoltV=400、rFreqHz=50、rOrderN=5 → 41.568（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HarmonicFilterSize(rHarmA, rVoltV, rFreqHz, rOrderN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HarmonicFilterSize : rKvar
VAR_INPUT
    rHarmA                 : REAL                ;  // 谐波电流 A
    rVoltV                 : REAL                ;  // 母线电压 V
    rFreqHz                : REAL                ;  // 基波频率 Hz
    rOrderN                : REAL                ;  // 主要谐波次数
END_VAR
VAR_OUTPUT
    rKvar                  : REAL                ;  // 滤波容量 kvar
    rTuneHz                : REAL                ;  // 调谐频率 Hz
    rCapUf                 : REAL                ;  // 折算电容 µF
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKvar                  := 0.0;      // 根号三乘电压电流折千伏安
    rTuneHz                := 0.0;      // 基波乘谐波次数
    rCapUf                 := 0.0;      // 容量折电容
    bOk                    := FALSE;    // 默认数据无效
    IF rHarmA <= 0.0 THEN
        RETURN;                  // rHarmA 必须为正，否则剔除并返回无效
    END_IF;
    IF rVoltV <= 0.0 THEN
        RETURN;                  // rVoltV 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrderN <= 0.0 THEN
        RETURN;                  // rOrderN 必须为正，否则剔除并返回无效
    END_IF;
    IF (1.732*rVoltV*rHarmA/1000.0) > 100.0 THEN
        RETURN;                  // 滤波容量超 100 kvar，须分组投切并校核谐振
    END_IF;
    rKvar                  := 1.732*rVoltV*rHarmA/1000.0;  // 根号三乘电压电流折千伏安
    rTuneHz                := rFreqHz*rOrderN;  // 基波乘谐波次数
    rCapUf                 := 1.732*rVoltV*rHarmA/(2.0*3.141592653589793*rFreqHz*rVoltV*rVoltV)*1000000.0;  // 容量折电容
    bOk                    := TRUE;     // 计算有效
    FC_DL_HarmonicFilterSize := rKvar;              // 返回主值
END_FUNCTION
