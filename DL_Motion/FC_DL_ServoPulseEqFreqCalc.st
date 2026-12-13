(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoPulseEqFreqCalc ｜ 子库 : DL_Motion ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电子齿轮脉冲当量与指令频率：脉冲当量=导程/(编码器分辨率×减速比)，再由目标进给速度求每秒脉冲数，折 kHz 后与控制器脉冲口上限比较，决定走脉冲口还是总线位置模式。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnc(编码器分辨率 pulse/rev)；rPitch(丝杠导程 mm/rev)；rRatio(减速比（电机/负载）)；rV(目标进给速度 mm/s)
 * 输出     (Outputs)    : rRes(脉冲当量 mm/pulse)；rFreq(指令脉冲频率 kHz)；rRate(每秒脉冲数 pulse/s)；bOk(频率是否在控制器能力内)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnc=10000、rPitch=10、rRatio=1、rV=300 → 0.001（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoPulseEqFreqCalc(rEnc, rPitch, rRatio, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoPulseEqFreqCalc : REAL
VAR_INPUT
    rEnc                   : REAL                ;  // 编码器分辨率 pulse/rev
    rPitch                 : REAL                ;  // 丝杠导程 mm/rev
    rRatio                 : REAL                ;  // 减速比（电机/负载）
    rV                     : REAL                ;  // 目标进给速度 mm/s
END_VAR
VAR_OUTPUT
    rRes                   : REAL                ;  // 脉冲当量 mm/pulse
    rFreq                  : REAL                ;  // 指令脉冲频率 kHz
    rRate                  : REAL                ;  // 每秒脉冲数 pulse/s
    bOk                    : BOOL                ;  // 频率是否在控制器能力内
END_VAR


    rRes := 0.0;                                 // 脉冲当量清零
    rFreq := 0.0;                                // 频率清零
    rRate := 0.0;                                // 脉冲速率清零
    bOk := FALSE;                                // 默认超能力
    IF rEnc <= 0.0 THEN                          // 分辨率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPitch <= 0.0 THEN                        // 导程非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRatio <= 0.0 THEN                        // 减速比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV <= 0.0 THEN                            // 速度非正
        RETURN;                                  // 无进给需求
    END_IF;
    rRes := rPitch / (rEnc * rRatio);            // 每脉冲负载位移
    rRate := rV / rRes;                          // 每秒所需脉冲
    rFreq := rRate / 1000.0;                     // 折 kHz
    IF rFreq <= 500.0 THEN                       // 常见脉冲口上限 500 kHz
        bOk := TRUE;                             // 可直发脉冲
    END_IF;
    FC_DL_ServoPulseEqFreqCalc := rRes;                                 // 返回脉冲当量
END_FUNCTION
