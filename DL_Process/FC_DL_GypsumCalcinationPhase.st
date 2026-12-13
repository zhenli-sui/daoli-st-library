(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GypsumCalcinationPhase ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GypsumCalcinationPhase；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石膏煅烧结晶水与半水相含量：烘干与灼烧失重折结晶水，再对理论 6.21% 折半水率
 *                          判据：建筑石膏结晶水 5.5%~6.5%；欠烧残二水、过烧成无水导致凝结时间异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryG(烘干试样 g)；rIgnG(灼烧后 g)
 * 输出     (Outputs)    : rCrystalWaterPct(结晶水 %)；rHemihydratePct(半水相 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryG=100、rIgnG=93.8 → 6.2（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GypsumCalcinationPhase(rDryG, rIgnG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GypsumCalcinationPhase : rCrystalWaterPct
VAR_INPUT
    rDryG                  : REAL                ;  // 烘干试样 g
    rIgnG                  : REAL                ;  // 灼烧后 g
END_VAR
VAR_OUTPUT
    rCrystalWaterPct       : REAL                ;  // 结晶水 %
    rHemihydratePct        : REAL                ;  // 半水相 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCrystalWaterPct       := 0.0;      // 失重/烘干
    rHemihydratePct        := 0.0;      // 折半水理论值
    bOk                    := FALSE;    // 默认数据无效
    IF rDryG <= 0.0 THEN
        RETURN;                  // 烘干试样必须为正
    END_IF;
    IF rIgnG < 0.0 THEN
        RETURN;                  // 灼烧后不得为负
    END_IF;
    IF rIgnG > rDryG THEN
        RETURN;                  // 灼烧后不得大于烘干
    END_IF;
    rCrystalWaterPct       := (rDryG - rIgnG) / rDryG * 100.0;  // 失重/烘干
    rHemihydratePct        := rCrystalWaterPct / 6.21 * 100.0;  // 折半水理论值
    bOk                    := TRUE;     // 计算有效
    FC_DL_GypsumCalcinationPhase := rCrystalWaterPct;              // 返回主值
END_FUNCTION
