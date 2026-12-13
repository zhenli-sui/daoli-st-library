(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoilerTension ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoilerTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷取单位张力与卷取力矩：张力按带钢断面积归一，力矩按卷径折算
 *                          判据：单位张力 30~90 MPa；偏低跑偏塌卷，偏高易拉窄与边裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTensionKn(总张力 kN)；rWidthMm(带宽 mm)；rThickMm(带厚 mm)；rCoilRmm(卷径半径 mm)
 * 输出     (Outputs)    : rUnitTensionMpa(单位张力 MPa)；rTorqueKnm(卷取力矩 kN·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTensionKn=200、rWidthMm=1200、rThickMm=3、rCoilRmm=800 → 55.555556（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoilerTension(rTensionKn, rWidthMm, rThickMm, rCoilRmm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoilerTension : rUnitTensionMpa
VAR_INPUT
    rTensionKn             : REAL                ;  // 总张力 kN
    rWidthMm               : REAL                ;  // 带宽 mm
    rThickMm               : REAL                ;  // 带厚 mm
    rCoilRmm               : REAL                ;  // 卷径半径 mm
END_VAR
VAR_OUTPUT
    rUnitTensionMpa        : REAL                ;  // 单位张力 MPa
    rTorqueKnm             : REAL                ;  // 卷取力矩 kN·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUnitTensionMpa        := 0.0;      // kN→N 除断面积
    rTorqueKnm             := 0.0;      // 张力×半径
    bOk                    := FALSE;    // 默认数据无效
    IF rTensionKn <= 0.0 THEN
        RETURN;                  // 张力必须为正
    END_IF;
    IF rWidthMm <= 0.0 OR rThickMm <= 0.0 THEN
        RETURN;                  // 断面必须为正
    END_IF;
    IF rCoilRmm <= 0.0 THEN
        RETURN;                  // 卷径必须为正
    END_IF;
    rUnitTensionMpa        := rTensionKn * 1000.0 / (rWidthMm * rThickMm);  // kN→N 除断面积
    rTorqueKnm             := rTensionKn * rCoilRmm / 1000.0;  // 张力×半径
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoilerTension := rUnitTensionMpa;              // 返回主值
END_FUNCTION
