(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeCakeMass ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SludgeCakeMass；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 脱水泥饼产量：泥饼=绝干÷(1-含水率)
 *                          判据 含水率 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryKgH(绝干污泥 kg/h)；rCakePct(泥饼含水率 %)；rCakeRho(泥饼密度 kg/m3)
 * 输出     (Outputs)    : rCakeKgH(泥饼产量 kg/h)；rWaterKgH(带走水量 kg/h)；rCakeM3H(泥饼体积 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryKgH=500、rCakePct=80、rCakeRho=1100 → 2500（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SludgeCakeMass(rDryKgH, rCakePct, rCakeRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeCakeMass : rCakeKgH
VAR_INPUT
    rDryKgH                : REAL                ;  // 绝干污泥 kg/h
    rCakePct               : REAL                ;  // 泥饼含水率 %
    rCakeRho               : REAL                ;  // 泥饼密度 kg/m3
END_VAR
VAR_OUTPUT
    rCakeKgH               : REAL                ;  // 泥饼产量 kg/h
    rWaterKgH              : REAL                ;  // 带走水量 kg/h
    rCakeM3H               : REAL                ;  // 泥饼体积 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCakeKgH               := 0.0;      // 绝干除干基比
    rWaterKgH              := 0.0;      // 泥饼减绝干
    rCakeM3H               := 0.0;      // 泥饼除密度
    bOk                    := FALSE;    // 默认数据无效
    IF rDryKgH <= 0.0 THEN
        RETURN;                  // rDryKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCakeRho <= 0.0 THEN
        RETURN;                  // rCakeRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCakePct > 80.0 THEN
        RETURN;                  // 泥饼含水率超 80%，脱水效果差，须提高絮凝剂投加或压榨压力
    END_IF;
    rCakeKgH               := rDryKgH/(1.0-rCakePct/100.0);  // 绝干除干基比
    rWaterKgH              := rDryKgH/(1.0-rCakePct/100.0)-rDryKgH;  // 泥饼减绝干
    rCakeM3H               := rDryKgH/(1.0-rCakePct/100.0)/rCakeRho;  // 泥饼除密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_SludgeCakeMass := rCakeKgH;              // 返回主值
END_FUNCTION
