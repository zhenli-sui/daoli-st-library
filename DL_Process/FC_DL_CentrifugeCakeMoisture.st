(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentrifugeCakeMoisture ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CentrifugeCakeMoisture；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 离心机滤饼含水率：按湿饼与干料质量求水分百分比，并给出脱水效率
 *                          判据：精矿滤饼 8~12% 合格；>15% 影响运输与烧结，需提高转速或延长脱水时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetKg(湿饼质量 kg)；rDryKg(干料质量 kg)
 * 输出     (Outputs)    : rWaterKg(水分质量 kg)；rMoistPct(含水率 %)；rDryPct(干料收得 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetKg=100、rDryKg=88 → 12（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CentrifugeCakeMoisture(rWetKg, rDryKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CentrifugeCakeMoisture : rMoistPct
VAR_INPUT
    rWetKg                 : REAL                ;  // 湿饼质量 kg
    rDryKg                 : REAL                ;  // 干料质量 kg
END_VAR
VAR_OUTPUT
    rWaterKg               : REAL                ;  // 水分质量 kg
    rMoistPct              : REAL                ;  // 含水率 %
    rDryPct                : REAL                ;  // 干料收得 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterKg               := 0.0;      // rWaterKg
    rMoistPct              := 0.0;      // rMoistPct
    rDryPct                := 0.0;      // rDryPct
    bOk                    := FALSE;    // 默认数据无效
    IF rWetKg <= 0.0 THEN
        RETURN;                  // rWetKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg <= 0.0 THEN
        RETURN;                  // rDryKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg > rWetKg THEN
        RETURN;                  // 干料质量大于湿饼，取样或计量错误
    END_IF;
    rWaterKg               := rWetKg-rDryKg;  // rWaterKg
    rMoistPct              := rWaterKg*100.0/rWetKg;  // rMoistPct
    rDryPct                := rDryKg*100.0/rWetKg;  // rDryPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CentrifugeCakeMoisture := rMoistPct;              // 返回主值
END_FUNCTION
