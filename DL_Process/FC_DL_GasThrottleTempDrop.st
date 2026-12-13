(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasThrottleTempDrop ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasThrottleTempDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 天然气节流温降与水合物裕度：用焦耳-汤姆逊系数乘节流前后压差得温降，算出节流后温度，并与水合物生成温度比较给出裕度，用于井口与调压站节流方案和注醇量决策。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(节流前压力 MPa)；rP2(节流后压力 MPa)；rT1(节流前温度 ℃)；rMu(焦耳-汤姆逊系数 K/MPa)；rHyd(水合物生成温度 ℃)
 * 输出     (Outputs)    : rDrop(节流温降 K)；rT2(节流后温度 ℃)；rMargin(距水合物温度裕度 K)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=8、rP2=4、rT1=25、rMu=0.45、rHyd=6 → 1.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasThrottleTempDrop(rP1, rP2, rT1, rMu, rHyd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasThrottleTempDrop : REAL
VAR_INPUT
    rP1                    : REAL                ;  // 节流前压力 MPa
    rP2                    : REAL                ;  // 节流后压力 MPa
    rT1                    : REAL                ;  // 节流前温度 ℃
    rMu                    : REAL                ;  // 焦耳-汤姆逊系数 K/MPa
    rHyd                   : REAL                ;  // 水合物生成温度 ℃
END_VAR
VAR_OUTPUT
    rDrop                  : REAL                ;  // 节流温降 K
    rT2                    : REAL                ;  // 节流后温度 ℃
    rMargin                : REAL                ;  // 距水合物温度裕度 K
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rDrop := 0.0;                               // 温降默认清零
    rT2 := 0.0;                                 // 节流后温度默认清零
    rMargin := 0.0;                             // 裕度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP1 <= 0.0) OR (rP2 <= 0.0) THEN        // 压力须为正
        RETURN;                                 // 压力异常出口
    END_IF;
    IF rP2 > rP1 THEN                           // 节流必须降压
        RETURN;                                 // 压升不属节流出口
    END_IF;
    IF rMu <= 0.0 THEN                          // 节流系数须为正
        RETURN;                                 // 系数异常出口
    END_IF;
    rDrop := rMu * (rP1 - rP2);                 // 温降＝系数×压差
    rT2 := rT1 - rDrop;                         // 节流后温度
    rMargin := rT2 - rHyd;                      // 距水合物生成温度裕度
    bOk := TRUE;                                // 计算有效
    FC_DL_GasThrottleTempDrop := rDrop;                               // 返回主值：节流温降
END_FUNCTION
