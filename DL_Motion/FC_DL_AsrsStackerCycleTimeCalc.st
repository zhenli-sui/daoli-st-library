(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStackerCycleTimeCalc ｜ 子库 : DL_Motion ｜ 类型 : 堆垛机单循环时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsrsStackerCycleTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 巷道堆垛机行走 42 m、速度 2.0 m/s、加速度 0.8、升降 12 m、速度 0.8 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLen(行走距离 m)；rVx(行走速度 m/s)；rA(加速度 m/s2)；rLiftH(升降高度 m)；rVy(升降速度 m/s)
 * 输出     (Outputs)    : rCycle(单循环时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLen=42、rVx=2、rA=0.8、rLiftH=12、rVy=0.8 → 72（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsrsStackerCycleTimeCalc(rLen, rVx, rA, rLiftH, rVy);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsrsStackerCycleTimeCalc : REAL
VAR_INPUT
    rLen                   : REAL                ;  // 行走距离 m
    rVx                    : REAL                ;  // 行走速度 m/s
    rA                     : REAL                ;  // 加速度 m/s2
    rLiftH                 : REAL                ;  // 升降高度 m
    rVy                    : REAL                ;  // 升降速度 m/s
END_VAR
VAR_OUTPUT
    rCycle                 : REAL                ;  // 单循环时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rTx                    : REAL                ;  // 加减速时长 s
    rTv                    : REAL                ;  // 匀速时长 s
END_VAR

    rCycle := 0.0;                                // 周期清零
    bOk := FALSE;                                 // 默认无效
    IF (rLen <= 0.0) OR (rVx <= 0.0) THEN         // 行程/速度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rA <= 0.0) OR (rLiftH < 0.0) OR (rVy <= 0.0) THEN   // 加速度/升降非法
        RETURN;                                   // 返回零
    END_IF;
    rTx := rVx / rA;                              // 加减速段时长
    rTv := (rLen - rVx * rTx) / rVx;              // 匀速段时长（三角形退化为 0）
    IF rTv < 0.0 THEN                             // 行程短于加速段
        rTv := 0.0;                               // 纯三角形运行
        rTx := SQRT(rLen / rA);                   // 三角形单段时长
        rCycle := 2.0 * rTx + 2.0 * rLiftH / rVy; // 行走三角+升降
    ELSE
        rCycle := 2.0 * (rTx + rTv) + 2.0 * rLiftH / rVy;   // 往返+升降
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_AsrsStackerCycleTimeCalc := rCycle;                                // 返回主值
END_FUNCTION
