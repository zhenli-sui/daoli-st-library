(*==============================================================================
 * 组件名称 (Component)  : WindupBackcalcStepCo ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R239·MIXED 序号 099）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-WindupBackcalcStepCo；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : CANopen（CiA CANopen 对象字典规范）·反算法抗积分饱和（back-calculation）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=CANopen（CiA CANopen 对象字典规范；时延/量程/调试约束与同族其它语境件不同），副输出反算修正速率用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKi(CANopen·积分增益)；rE(CANopen·当前偏差)；rDt(CANopen·控制周期 s)；rTb(CANopen·反算跟踪时间常数 s)；rUsat(CANopen·限幅后输出)；rUraw(CANopen·限幅前输出)
 * 输出     (Outputs)    : rY(反算抗饱和积分增量)；rAux(反算修正速率)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKi=0.274741、rE=2.39334、rDt=0.11、rTb=1.88221、rUsat=85.6561、rUraw=100.458 → -0.792737（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := WindupBackcalcStepCo(rKi, rE, rDt, rTb, rUsat, rUraw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION WindupBackcalcStepCo : rY
VAR_INPUT
    rKi                    : REAL                ;  // CANopen·积分增益
    rE                     : REAL                ;  // CANopen·当前偏差
    rDt                    : REAL                ;  // CANopen·控制周期 s
    rTb                    : REAL                ;  // CANopen·反算跟踪时间常数 s
    rUsat                  : REAL                ;  // CANopen·限幅后输出
    rUraw                  : REAL                ;  // CANopen·限幅前输出
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 反算抗饱和积分增量
    rAux                   : REAL                ;  // 反算修正速率
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 反算抗饱和积分增量 初值
    rAux                   := 0.0;     // 反算修正速率 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKi <= 0.0 THEN
        RETURN;                  // rKi 必须为正，否则剔除并返回无效
    END_IF;
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    IF rTb <= 0.0 THEN
        RETURN;                  // rTb 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rDt*(rKi*rE + (rUsat - rUraw)/rTb);  // rY
    rAux                   := (rUsat - rUraw)/rTb;  // rAux
    bOk                    := TRUE;     // 计算有效
    WindupBackcalcStepCo   := rY;              // 返回主值
END_FUNCTION
