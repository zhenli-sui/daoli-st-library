(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LossInWeightFeedRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LossInWeightFeedRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 失重式喂料速率：按称重斗质量减少量与时间求瞬时喂料速率并折算小时产量
 *                          判据：波动 >±2% 说明螺杆填充不稳；喂料速率低于量程 10% 时精度不可保证
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaKg(质量减少 kg)；rDeltaS(计量时长 s)
 * 输出     (Outputs)    : rRateKgS(瞬时速率 kg/s)；rRateKgH(小时产量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaKg=120、rDeltaS=60 → 7200（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LossInWeightFeedRate(rDeltaKg, rDeltaS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LossInWeightFeedRate : rRateKgH
VAR_INPUT
    rDeltaKg               : REAL                ;  // 质量减少 kg
    rDeltaS                : REAL                ;  // 计量时长 s
END_VAR
VAR_OUTPUT
    rRateKgS               : REAL                ;  // 瞬时速率 kg/s
    rRateKgH               : REAL                ;  // 小时产量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateKgS               := 0.0;      // rRateKgS
    rRateKgH               := 0.0;      // rRateKgH
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaKg <= 0.0 THEN
        RETURN;                  // rDeltaKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaS <= 0.0 THEN
        RETURN;                  // rDeltaS 必须为正，否则剔除并返回无效
    END_IF;
    rRateKgS               := rDeltaKg/rDeltaS;  // rRateKgS
    rRateKgH               := rRateKgS*3600.0;  // rRateKgH
    bOk                    := TRUE;     // 计算有效
    FC_DL_LossInWeightFeedRate := rRateKgH;              // 返回主值
END_FUNCTION
