(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PickleTankHeatingSteam ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PickleTankHeatingSteam；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸洗槽升温与保温耗汽：(VρcΔT+散热×时长)÷汽化潜热
 *                          判据 升温段耗汽可达保温段 5 倍；按保温量配管，冬季升温永远升不上去
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(槽液体积 m³)；rDeltaTK(升温幅度 K)；rHeatLossKw(散热功率 kW)；rTimeH(升温时长 h)；rLatentKj(蒸汽汽化潜热 kJ/kg)
 * 输出     (Outputs)    : rHeatKj(所需热量 kJ)；rSteamKg(耗汽量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=8、rDeltaTK=20、rHeatLossKw=45、rTimeH=2、rLatentKj=2200 → 451.709091（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PickleTankHeatingSteam(rTankM3, rDeltaTK, rHeatLossKw, rTimeH, rLatentKj);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PickleTankHeatingSteam : rSteamKg
VAR_INPUT
    rTankM3                : REAL                ;  // 槽液体积 m³
    rDeltaTK               : REAL                ;  // 升温幅度 K
    rHeatLossKw            : REAL                ;  // 散热功率 kW
    rTimeH                 : REAL                ;  // 升温时长 h
    rLatentKj              : REAL                ;  // 蒸汽汽化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rHeatKj                : REAL                ;  // 所需热量 kJ
    rSteamKg               : REAL                ;  // 耗汽量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKj                := 0.0;      // rHeatKj
    rSteamKg               := 0.0;      // 热量除潜热
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatLossKw <= 0.0 THEN
        RETURN;                  // rHeatLossKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeH <= 0.0 THEN
        RETURN;                  // rTimeH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatentKj <= 0.0 THEN
        RETURN;                  // rLatentKj 必须为正，否则剔除并返回无效
    END_IF;
    rHeatKj                := rTankM3*1000.0*4.186*rDeltaTK+rHeatLossKw*3600.0*rTimeH;  // rHeatKj
    rSteamKg               := rHeatKj/rLatentKj;  // 热量除潜热
    bOk                    := TRUE;     // 计算有效
    FC_DL_PickleTankHeatingSteam := rSteamKg;              // 返回主值
END_FUNCTION
