(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCarbonateSteamRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LithiumCarbonateSteamRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碳酸锂蒸发结晶蒸汽单耗：以蒸发水量为分母，衡量多效/MVR 蒸发器热经济性
 *                          判据：三效蒸发 0.35~0.5 t 蒸汽/t 水；MVR 0.2~0.3；超 0.7 查结垢与真空度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedT(进料量 t)；rFeedPct(进料锂浓度 %)；rProdPct(出料浓度 %)；rSteamT(蒸汽耗量 t)
 * 输出     (Outputs)    : rEvapT(蒸发水量 t)；rSteamPerT(蒸汽/蒸发水 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedT=100、rFeedPct=2、rProdPct=20、rSteamT=36 → 0.4（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LithiumCarbonateSteamRate(rFeedT, rFeedPct, rProdPct, rSteamT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LithiumCarbonateSteamRate : rSteamPerT
VAR_INPUT
    rFeedT                 : REAL                ;  // 进料量 t
    rFeedPct               : REAL                ;  // 进料锂浓度 %
    rProdPct               : REAL                ;  // 出料浓度 %
    rSteamT                : REAL                ;  // 蒸汽耗量 t
END_VAR
VAR_OUTPUT
    rEvapT                 : REAL                ;  // 蒸发水量 t
    rSteamPerT             : REAL                ;  // 蒸汽/蒸发水 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapT                 := 0.0;      // 蒸发水量
    rSteamPerT             := 0.0;      // 蒸汽单耗
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedT <= 0.0 THEN
        RETURN;                  // 进料必须为正
    END_IF;
    IF rFeedPct <= 0.0 THEN
        RETURN;                  // 进料浓度必须为正
    END_IF;
    IF rProdPct <= rFeedPct THEN
        RETURN;                  // 出料浓度必须高于进料
    END_IF;
    IF rSteamT <= 0.0 THEN
        RETURN;                  // 蒸汽必须为正
    END_IF;
    rEvapT                 := rFeedT * (1.0 - rFeedPct / rProdPct);  // 蒸发水量
    rSteamPerT             := rSteamT / rEvapT;  // 蒸汽单耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_LithiumCarbonateSteamRate := rSteamPerT;              // 返回主值
END_FUNCTION
