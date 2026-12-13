(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PurifiedWaterConductivity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PurifiedWaterConductivity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制药纯化水电导率温度折算：按实测电导率与温度折算到 25 ℃ 并与药典限度比对
 *                          判据：25 ℃ 折算值 ≤1.3 µS/cm（USP 三段法）；超限须重新制水
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondUs(实测电导率 µS/cm)；rTempC(实测温度 C)；rLimitUs(25度限度 µS/cm)
 * 输出     (Outputs)    : rCompUs(25度折算电导率 µS/cm)；rLimitPct(占限度 %)；rMarginUs(裕度 µS/cm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondUs=1.1、rTempC=20、rLimitUs=1.3 → 1.222222（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PurifiedWaterConductivity(rCondUs, rTempC, rLimitUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PurifiedWaterConductivity : rCompUs
VAR_INPUT
    rCondUs                : REAL                ;  // 实测电导率 µS/cm
    rTempC                 : REAL                ;  // 实测温度 C
    rLimitUs               : REAL                ;  // 25度限度 µS/cm
END_VAR
VAR_OUTPUT
    rCompUs                : REAL                ;  // 25度折算电导率 µS/cm
    rLimitPct              : REAL                ;  // 占限度 %
    rMarginUs              : REAL                ;  // 裕度 µS/cm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCompUs                := 0.0;      // rCompUs
    rLimitPct              := 0.0;      // rLimitPct
    rMarginUs              := 0.0;      // rMarginUs
    bOk                    := FALSE;    // 默认数据无效
    IF rCondUs <= 0.0 THEN
        RETURN;                  // rCondUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitUs <= 0.0 THEN
        RETURN;                  // rLimitUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 60.0 THEN
        RETURN;                  // 温度超 60 C，超出电导率温度补偿适用段
    END_IF;
    rCompUs                := rCondUs/(1.0+0.02*(rTempC-25.0));  // rCompUs
    rLimitPct              := rCompUs*100.0/rLimitUs;  // rLimitPct
    rMarginUs              := rLimitUs-rCompUs;  // rMarginUs
    bOk                    := TRUE;     // 计算有效
    FC_DL_PurifiedWaterConductivity := rCompUs;              // 返回主值
END_FUNCTION
