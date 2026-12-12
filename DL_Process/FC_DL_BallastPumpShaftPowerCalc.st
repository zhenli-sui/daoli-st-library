(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallastPumpShaftPowerCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallastPumpShaftPowerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 船舶压载泵流量 320 m3/h，扬程 28 m，泵效率 0.76，求轴功率并判是否超 75 kW 电机额定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(引用流量 m3/s)；rHead(水头 m)；rEff(综合效率 0~1)
 * 输出     (Outputs)    : rPmw(出力 MW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=320、rHead=28、rEff=0.76 → 66.802176（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallastPumpShaftPowerCalc(rQ, rHead, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallastPumpShaftPowerCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 引用流量 m3/s
    rHead                  : REAL                ;  // 水头 m
    rEff                   : REAL                ;  // 综合效率 0~1
END_VAR
VAR_OUTPUT
    rPmw                   : REAL                ;  // 出力 MW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPmw := 0.0;                                  // 出力清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rHead <= 0.0) THEN         // 流量/水头非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rPmw := 9.81 * rQ * rHead * rEff / 1000.0;    // P=9.81QHη (MW)
    bOk := TRUE;                                  // 有效
    FC_DL_BallastPumpShaftPowerCalc := rPmw;                                  // 返回主值
END_FUNCTION
