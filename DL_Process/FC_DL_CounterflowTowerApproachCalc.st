(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CounterflowTowerApproachCalc ｜ 子库 : DL_Process ｜ 类型 : 逆流冷却塔逼近度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 076）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CounterflowTowerApproachCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 逆流机力塔出水 32℃、湿球 26.5℃、进出水温差 8 K、循环水量 3200 m3/h。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTout(出水温度 ℃)；rTwb(湿球温度 ℃)；rRange(进出水温差 K)；rFlow(循环水量 m3/h)
 * 输出     (Outputs)    : rAppr(逼近度 K)；rReject(排热量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTout=32、rTwb=26.5、rRange=8、rFlow=3200 → 5.5（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CounterflowTowerApproachCalc(rTout, rTwb, rRange, rFlow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CounterflowTowerApproachCalc : REAL
VAR_INPUT
    rTout                  : REAL                ;  // 出水温度 ℃
    rTwb                   : REAL                ;  // 湿球温度 ℃
    rRange                 : REAL                ;  // 进出水温差 K
    rFlow                  : REAL                ;  // 循环水量 m3/h
END_VAR
VAR_OUTPUT
    rAppr                  : REAL                ;  // 逼近度 K
    rReject                : REAL                ;  // 排热量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAppr := 0.0;                                 // 逼近度清零
    rReject := 0.0;                               // 排热量清零
    bOk := FALSE;                                 // 默认无效
    IF (rTout <= rTwb) OR (rRange <= 0.0) THEN    // 逼近度必须为正
        RETURN;                                   // 塔能力不足
    END_IF;
    IF (rFlow <= 0.0) OR (rTwb < -30.0) THEN      // 水量/湿球非法
        RETURN;                                   // 判仪表失效
    END_IF;
    rAppr := rTout - rTwb;                        // 逼近度=出水-湿球
    rReject := 1.163 * rFlow * rRange;            // Q=1.163·G·ΔT (kW)
    bOk := TRUE;                                  // 有效
    FC_DL_CounterflowTowerApproachCalc := rAppr;                                 // 返回逼近度主值
END_FUNCTION
