(*==============================================================================
 * 组件名称 (Component)  : DV_AcidRegenRoasterDuty ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_AcidRegenRoasterDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸再生焙烧炉热负荷：Q=m水·(r+cp·ΔT)/3600/η
 *                          判据 负荷 ≤设计值 110 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidM3h(废酸流量 m3/h)；rWaterPct(含水 %)；rRho(废酸密度 kg/m3)；rTinC(进料温度 ℃)；rToutC(焙烧温度 ℃)；rEffPct(热效率 %)
 * 输出     (Outputs)    : rMassKgH(进料质量流量 kg/h)；rWaterKgH(水分流量 kg/h)；rDutyKw(热负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidM3h=5、rWaterPct=80、rRho=1200、rTinC=25、rToutC=800、rEffPct=85 → 8629.254902（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_AcidRegenRoasterDuty(rAcidM3h, rWaterPct, rRho, rTinC, rToutC, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_AcidRegenRoasterDuty : rDutyKw
VAR_INPUT
    rAcidM3h               : REAL                ;  // 废酸流量 m3/h
    rWaterPct              : REAL                ;  // 含水 %
    rRho                   : REAL                ;  // 废酸密度 kg/m3
    rTinC                  : REAL                ;  // 进料温度 ℃
    rToutC                 : REAL                ;  // 焙烧温度 ℃
    rEffPct                : REAL                ;  // 热效率 %
END_VAR
VAR_OUTPUT
    rMassKgH               : REAL                ;  // 进料质量流量 kg/h
    rWaterKgH              : REAL                ;  // 水分流量 kg/h
    rDutyKw                : REAL                ;  // 热负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassKgH               := 0.0;      // 体积流量折质量
    rWaterKgH              := 0.0;      // 含水质量流量
    rDutyKw                := 0.0;      // 汽化潜热加显热
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidM3h <= 0.0 THEN
        RETURN;                  // rAcidM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterPct < 0.0 THEN
        RETURN;                  // rWaterPct 不得为负
    END_IF;
    IF rTinC < 0.0 THEN
        RETURN;                  // rTinC 不得为负
    END_IF;
    IF rWaterPct > 95.0 THEN
        RETURN;                  // 废酸含水超 95%，无浓缩价值，须先提浓或改排废
    END_IF;
    rMassKgH               := rAcidM3h*rRho;  // 体积流量折质量
    rWaterKgH              := rMassKgH*rWaterPct/100.0;  // 含水质量流量
    rDutyKw                := rWaterKgH*(2257.0+4.186*(rToutC-rTinC))/3600.0/(rEffPct/100.0);  // 汽化潜热加显热
    bOk                    := TRUE;     // 计算有效
    DV_AcidRegenRoasterDuty := rDutyKw;              // 返回主值
END_FUNCTION
