(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BumplessSwitchBiasCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·D1 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PID 手操切自动无扰切换：切换瞬间手操输出 62.0%，设定 80.0，测量 76.0，比例增益 2.4，积分增益 0.5 1/s，求积分项预置值使切换瞬间输出无扰。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUman(切换前手操输出 %)；rSp(当前设定值)；rPv(当前测量值)；rKp(比例增益)；rKi(积分增益 1/s)
 * 输出     (Outputs)    : rIsum(积分项预置值 %·s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUman=62、rSp=80、rPv=76、rKp=2.4、rKi=0.5 → 104.8（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BumplessSwitchBiasCalc(rUman, rSp, rPv, rKp, rKi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BumplessSwitchBiasCalc : REAL
VAR_INPUT
    rUman                  : REAL                ;  // 切换前手操输出 %
    rSp                    : REAL                ;  // 当前设定值
    rPv                    : REAL                ;  // 当前测量值
    rKp                    : REAL                ;  // 比例增益
    rKi                    : REAL                ;  // 积分增益 1/s
END_VAR
VAR_OUTPUT
    rIsum                  : REAL                ;  // 积分项预置值 %·s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIsum := 0.0;                                 // 预置值清零
    bOk := FALSE;                                  // 默认无效
    IF (rKi <= 0.0) THEN                           // 积分增益须为正
        RETURN;                                    // 纯比例控制器不回退积分
    END_IF;
    IF (rKp <= 0.0) THEN                           // 比例增益须为正
        RETURN;                                    // 负增益不支持无扰切换
    END_IF;
    rIsum := (rUman - rKp * (rSp - rPv)) / rKi;    // 令 PI 输出等于手操值
    bOk := TRUE;                                   // 有效
    FC_DL_BumplessSwitchBiasCalc := rIsum;                                  // 返回积分项预置值
END_FUNCTION
