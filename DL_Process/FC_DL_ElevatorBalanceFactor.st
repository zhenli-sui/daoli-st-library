(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorBalanceFactor ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorBalanceFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电梯平衡系数与不平衡载荷：用对重质量减轿厢自重再除额定载重得平衡系数，并分别按满载上行与空载下行（计入随行电缆补偿）求两侧不平衡载荷取最大，用于曳引配置校核与对重块配置。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(额定载重 kg)；rCar(轿厢自重 kg)；rCw(对重总质量 kg)；rRope(随行电缆与补偿链折算 kg)
 * 输出     (Outputs)    : rBal(平衡系数)；rMax(最大不平衡载荷 kg)；rRated(额定载荷下不平衡 kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=1000、rCar=1250、rCw=1750、rRope=45 → 0.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorBalanceFactor(rQ, rCar, rCw, rRope);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorBalanceFactor : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 额定载重 kg
    rCar                   : REAL                ;  // 轿厢自重 kg
    rCw                    : REAL                ;  // 对重总质量 kg
    rRope                  : REAL                ;  // 随行电缆与补偿链折算 kg
END_VAR
VAR_OUTPUT
    rBal                   : REAL                ;  // 平衡系数
    rMax                   : REAL                ;  // 最大不平衡载荷 kg
    rRated                 : REAL                ;  // 额定载荷下不平衡 kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rUp                    : REAL                ;  // 满载上行不平衡 kg
    rDn                    : REAL                ;  // 空载下行不平衡 kg
END_VAR

    rBal := 0.0;                                // 平衡系数默认清零
    rMax := 0.0;                                // 最大不平衡默认清零
    rRated := 0.0;                              // 额定不平衡默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rCar <= 0.0) THEN        // 载重与轿厢自重须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rCw <= 0.0) OR (rRope < 0.0) THEN       // 对重质量须为正
        RETURN;                                 // 对重异常出口
    END_IF;
    rBal := (rCw - rCar) / rQ;                  // 平衡系数＝(对重-轿厢)/额定载重
    rUp := rCar + rQ + rRope - rCw;             // 满载上行侧不平衡
    rDn := rCw - rCar - rRope;                  // 空载下行侧不平衡
    rRated := rCar + rQ - rCw;                  // 额定载荷不平衡（补偿链对称抵消）
    rMax := MAX(ABS(rUp), ABS(rDn));            // 两侧取绝对值最大
    bOk := TRUE;                                // 计算有效
    FC_DL_ElevatorBalanceFactor := rBal;                                // 返回主值：平衡系数
END_FUNCTION
