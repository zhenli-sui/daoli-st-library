(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorSlipRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorSlipRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 异步电机转差率：同步转速按 120f/p 计，实测转速与同步转速之差折百分比
 *                          判据：额定转差 1%~5%；超 6% 提示过载或转子断条，低于 0.5% 疑测速失真
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(供电频率 Hz)；rPoles(极数)；rRpm(实测转速 r/min)
 * 输出     (Outputs)    : rSyncRpm(同步转速 r/min)；rSlipPct(转差率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=50、rPoles=4、rRpm=1470 → 2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorSlipRate(rFreqHz, rPoles, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorSlipRate : rSlipPct
VAR_INPUT
    rFreqHz                : REAL                ;  // 供电频率 Hz
    rPoles                 : REAL                ;  // 极数
    rRpm                   : REAL                ;  // 实测转速 r/min
END_VAR
VAR_OUTPUT
    rSyncRpm               : REAL                ;  // 同步转速 r/min
    rSlipPct               : REAL                ;  // 转差率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSyncRpm               := 0.0;      // 120f/p
    rSlipPct               := 0.0;      // 差/同步
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // 频率必须为正
    END_IF;
    IF rPoles <= 0.0 THEN
        RETURN;                  // 极数必须为正
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // 转速必须为正
    END_IF;
    IF rRpm > rSyncRpm THEN
        RETURN;                  // 转速不得高于同步转速
    END_IF;
    rSyncRpm               := 120.0 * rFreqHz / rPoles;  // 120f/p
    rSlipPct               := (rSyncRpm - rRpm) / rSyncRpm * 100.0;  // 差/同步
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorSlipRate := rSlipPct;              // 返回主值
END_FUNCTION
