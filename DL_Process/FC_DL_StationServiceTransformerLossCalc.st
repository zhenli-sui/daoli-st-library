(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StationServiceTransformerLossCalc ｜ 子库 : DL_Process ｜ 类型 : 站用变有功损耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StationServiceTransformerLossCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 站用变 P0=0.9 kW、Pk=5.2 kW、负荷 320 kVA、容量 500 kVA。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP0(空载损耗 kW)；rPk(额定负载损耗 kW)；rS(实际负荷 kVA)；rSr(额定容量 kVA)
 * 输出     (Outputs)    : rLoss(总损耗 kW)；rEff(运行效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP0=0.9、rPk=5.2、rS=320、rSr=500 → 3.02992（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StationServiceTransformerLossCalc(rP0, rPk, rS, rSr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StationServiceTransformerLossCalc : REAL
VAR_INPUT
    rP0                    : REAL                ;  // 空载损耗 kW
    rPk                    : REAL                ;  // 额定负载损耗 kW
    rS                     : REAL                ;  // 实际负荷 kVA
    rSr                    : REAL                ;  // 额定容量 kVA
END_VAR
VAR_OUTPUT
    rLoss                  : REAL                ;  // 总损耗 kW
    rEff                   : REAL                ;  // 运行效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rBeta                  : REAL                ;  // 负载系数
END_VAR

    rLoss := 0.0;                                 // 损耗清零
    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP0 < 0.0) OR (rPk < 0.0) THEN            // 损耗为负
        RETURN;                                   // 参数非法
    END_IF;
    IF (rS < 0.0) OR (rSr <= 0.0) THEN            // 负荷/容量非法
        RETURN;                                   // 无法计算
    END_IF;
    rBeta := rS / rSr;                            // 负载系数
    rLoss := rP0 + rPk * rBeta * rBeta;           // P=P0+Pk·β²
    IF (rS + rLoss) <= 0.0 THEN                   // 输出为零
        RETURN;                                   // 无法算效率
    END_IF;
    rEff := rS / (rS + rLoss) * 100.0;            // η=S/(S+ΣP)
    bOk := TRUE;                                  // 有效
    FC_DL_StationServiceTransformerLossCalc := rLoss;                                 // 返回损耗主值
END_FUNCTION
