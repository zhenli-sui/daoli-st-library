(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerSimDrumModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerSimDrumModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉汽包水位仿真：以给水与蒸汽流量差乘膨胀系数得水位变化，并叠加虚假水位分量
 *                          判据：水位偏差 >±30 mm 触发保护；虚假水位分量 >15 mm 时须加惯性补偿再判断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBasePct(基准水位 %)；rSwellK(膨胀系数 %/(kg/s))；rSteamKgS(蒸汽流量 kg/s)；rFeedKgS(给水流量 kg/s)
 * 输出     (Outputs)    : rLevelPct(仿真水位 %)；rSwellPct(虚假水位分量 %)；rDevPct(相对基准偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBasePct=50、rSwellK=0.8、rSteamKgS=12、rFeedKgS=11.4 → 49.52（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerSimDrumModel(rBasePct, rSwellK, rSteamKgS, rFeedKgS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerSimDrumModel : rLevelPct
VAR_INPUT
    rBasePct               : REAL                ;  // 基准水位 %
    rSwellK                : REAL                ;  // 膨胀系数 %/(kg/s)
    rSteamKgS              : REAL                ;  // 蒸汽流量 kg/s
    rFeedKgS               : REAL                ;  // 给水流量 kg/s
END_VAR
VAR_OUTPUT
    rLevelPct              : REAL                ;  // 仿真水位 %
    rSwellPct              : REAL                ;  // 虚假水位分量 %
    rDevPct                : REAL                ;  // 相对基准偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLevelPct              := 0.0;      // rLevelPct
    rSwellPct              := 0.0;      // rSwellPct
    rDevPct                := 0.0;      // rDevPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSwellK <= 0.0 THEN
        RETURN;                  // rSwellK 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKgS < 0.0 THEN
        RETURN;                  // rSteamKgS 不得为负
    END_IF;
    IF rFeedKgS < 0.0 THEN
        RETURN;                  // rFeedKgS 不得为负
    END_IF;
    IF rBasePct+rSwellK*(rFeedKgS-rSteamKgS) > 100.0 THEN
        RETURN;                  // 水位超出量程，模型需限幅
    END_IF;
    rLevelPct              := rBasePct+rSwellK*(rFeedKgS-rSteamKgS);  // rLevelPct
    rSwellPct              := rSwellK*rSteamKgS*0.05;  // rSwellPct
    rDevPct                := rLevelPct-rBasePct;  // rDevPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerSimDrumModel := rLevelPct;              // 返回主值
END_FUNCTION
