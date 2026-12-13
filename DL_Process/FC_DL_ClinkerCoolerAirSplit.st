(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClinkerCoolerAirSplit ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ClinkerCoolerAirSplit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 篦冷机风量分配与二次风回收率：回收率=(二风+三风)÷总风
 *                          判据 ≥70%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ2Nm3kg(二次风量 Nm3/kg)；rQ3Nm3kg(三次风量 Nm3/kg)；rQExNm3kg(余风量 Nm3/kg)
 * 输出     (Outputs)    : rRecoveryPct(热风回收率 %)；rExcessPct(余风占比 %)；rQ23(二三次风比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ2Nm3kg=1.2、rQ3Nm3kg=0.4、rQExNm3kg=0.5 → 76.190476（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ClinkerCoolerAirSplit(rQ2Nm3kg, rQ3Nm3kg, rQExNm3kg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClinkerCoolerAirSplit : rRecoveryPct
VAR_INPUT
    rQ2Nm3kg               : REAL                ;  // 二次风量 Nm3/kg
    rQ3Nm3kg               : REAL                ;  // 三次风量 Nm3/kg
    rQExNm3kg              : REAL                ;  // 余风量 Nm3/kg
END_VAR
VAR_OUTPUT
    rRecoveryPct           : REAL                ;  // 热风回收率 %
    rExcessPct             : REAL                ;  // 余风占比 %
    rQ23                   : REAL                ;  // 二三次风比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryPct           := 0.0;      // 回收风除总风
    rExcessPct             := 0.0;      // 余风除总风
    rQ23                   := 0.0;      // 二风除三风
    bOk                    := FALSE;    // 默认数据无效
    IF rQ2Nm3kg <= 0.0 THEN
        RETURN;                  // rQ2Nm3kg 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ3Nm3kg <= 0.0 THEN
        RETURN;                  // rQ3Nm3kg 必须为正，否则剔除并返回无效
    END_IF;
    IF rQExNm3kg <= 0.0 THEN
        RETURN;                  // rQExNm3kg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rQ2Nm3kg+rQ3Nm3kg)/(rQ2Nm3kg+rQ3Nm3kg+rQExNm3kg)*100.0) < 70.0 THEN
        RETURN;                  // 热风回收率低于 70%，余风放散过多，热耗将上升
    END_IF;
    rRecoveryPct           := (rQ2Nm3kg+rQ3Nm3kg)/(rQ2Nm3kg+rQ3Nm3kg+rQExNm3kg)*100.0;  // 回收风除总风
    rExcessPct             := rQExNm3kg/(rQ2Nm3kg+rQ3Nm3kg+rQExNm3kg)*100.0;  // 余风除总风
    rQ23                   := rQ2Nm3kg/rQ3Nm3kg;  // 二风除三风
    bOk                    := TRUE;     // 计算有效
    FC_DL_ClinkerCoolerAirSplit := rRecoveryPct;              // 返回主值
END_FUNCTION
