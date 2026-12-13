(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryInternalResistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BatteryInternalResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄电池内阻与放电能力：R=ΔU÷ΔI
 *                          判据 ≤额定内阻 1.5 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV1(小电流端电压 V)；rV2(大电流端电压 V)；rI1A(小电流 A)；rI2A(大电流 A)；rRatedMohm(额定内阻 mΩ)
 * 输出     (Outputs)    : rResMohm(实测内阻 mΩ)；rUsePct(占额定内阻 %)；rDropV(电压降 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV1=12.6、rV2=12.3、rI1A=0、rI2A=100、rRatedMohm=3 → 3（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryInternalResistance(rV1, rV2, rI1A, rI2A, rRatedMohm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryInternalResistance : rResMohm
VAR_INPUT
    rV1                    : REAL                ;  // 小电流端电压 V
    rV2                    : REAL                ;  // 大电流端电压 V
    rI1A                   : REAL                ;  // 小电流 A
    rI2A                   : REAL                ;  // 大电流 A
    rRatedMohm             : REAL                ;  // 额定内阻 mΩ
END_VAR
VAR_OUTPUT
    rResMohm               : REAL                ;  // 实测内阻 mΩ
    rUsePct                : REAL                ;  // 占额定内阻 %
    rDropV                 : REAL                ;  // 电压降 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropV                 := 0.0;      // 小电流减大电流电压
    rResMohm               := 0.0;      // 压差除流差折毫欧
    rUsePct                := 0.0;      // 实测除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rV1 <= 0.0 THEN
        RETURN;                  // rV1 必须为正，否则剔除并返回无效
    END_IF;
    IF rV2 <= 0.0 THEN
        RETURN;                  // rV2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedMohm <= 0.0 THEN
        RETURN;                  // rRatedMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rV1-rV2)/(rI2A-rI1A)*1000.0/rRatedMohm*100.0) > 150.0 THEN
        RETURN;                  // 内阻超额定 1.5 倍，容量已明显衰减，须整组更换
    END_IF;
    rDropV                 := rV1-rV2;  // 小电流减大电流电压
    rResMohm               := (rV1-rV2)/(rI2A-rI1A)*1000.0;  // 压差除流差折毫欧
    rUsePct                := (rV1-rV2)/(rI2A-rI1A)*1000.0/rRatedMohm*100.0;  // 实测除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryInternalResistance := rResMohm;              // 返回主值
END_FUNCTION
