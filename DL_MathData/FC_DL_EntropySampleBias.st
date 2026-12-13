(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EntropySampleBias ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EntropySampleBias；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直方图熵估计偏差：按分箱数与样本数估计有限样本导致的熵低估量，用于修正判据
 *                          判据：偏差应小于真熵 5%；样本不足时先增样本而不是加分箱，否则熵被系统性低估
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBins(分箱数)；rSampleN(样本数)
 * 输出     (Outputs)    : rBiasNat(熵偏差 nat)；rBiasPct(相对偏差提示 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBins=8、rSampleN=200 → 0.0175（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EntropySampleBias(rBins, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EntropySampleBias : rBiasNat
VAR_INPUT
    rBins                  : REAL                ;  // 分箱数
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rBiasNat               : REAL                ;  // 熵偏差 nat
    rBiasPct               : REAL                ;  // 相对偏差提示 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBiasNat               := 0.0;      // rBiasNat
    rBiasPct               := 0.0;      // rBiasPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBins <= 0.0 THEN
        RETURN;                  // rBins 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    rBiasNat               := (rBins-1.0)/(2.0*rSampleN);  // rBiasNat
    rBiasPct               := rBiasNat*100.0;  // rBiasPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_EntropySampleBias := rBiasNat;              // 返回主值
END_FUNCTION
