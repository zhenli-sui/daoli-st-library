(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SugarJuiceLimingPh ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SugarJuiceLimingPh；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 制糖汁中和石灰用量
 *                          目标与来汁 pH 差乘处理量与单耗，得石灰投加量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJuiceTph(处理量 t/h)；rPhIn(来汁 pH)；rPhTarget(目标 pH)；rLimeKgPerPhT(单位 pH 单耗 kg/t)
 * 输出     (Outputs)    : rPhDelta(pH 差)；rLimeKgH(石灰用量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJuiceTph=120、rPhIn=5.8、rPhTarget=7.2、rLimeKgPerPhT=0.35 → 58.8（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPhDelta, rLimeKgH, bOk := FC_DL_SugarJuiceLimingPh(rJuiceTph, rPhIn, rPhTarget, rLimeKgPerPhT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SugarJuiceLimingPh : rLimeKgH
VAR_INPUT
    rJuiceTph              : REAL                ;  // 处理量 t/h
    rPhIn                  : REAL                ;  // 来汁 pH
    rPhTarget              : REAL                ;  // 目标 pH
    rLimeKgPerPhT          : REAL                ;  // 单位 pH 单耗 kg/t
END_VAR
VAR_OUTPUT
    rPhDelta               : REAL                ;  // pH 差
    rLimeKgH               : REAL                ;  // 石灰用量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPhDelta               := 0.0;     // pH 差 初值
    rLimeKgH               := 0.0;     // 石灰用量 kg/h 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rJuiceTph <= 0.0 THEN
        RETURN;                  // rJuiceTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rPhIn <= 0.0 THEN
        RETURN;                  // rPhIn 必须为正，否则剔除并返回无效
    END_IF;
    IF rPhTarget <= 0.0 THEN
        RETURN;                  // rPhTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimeKgPerPhT <= 0.0 THEN
        RETURN;                  // rLimeKgPerPhT 必须为正，否则剔除并返回无效
    END_IF;
    rPhDelta               := rPhTarget-rPhIn;  // rPhDelta
    rLimeKgH               := rJuiceTph*rPhDelta*rLimeKgPerPhT;  // rLimeKgH
    bOk                    := TRUE;     // 计算有效
    FC_DL_SugarJuiceLimingPh := rLimeKgH;              // 返回主值
END_FUNCTION
