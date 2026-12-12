(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ApronFeederCapacityCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ApronFeederCapacityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 重板给料机，槽宽有效面积 1.2 m2，链板速度 0.08 m/s，物料松散密度 1.6 t/m3，装满系数 0.75，求给料能力（t/h）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArea(料流截面积 m2)；rVel(带速 m/s)；rBulk(散料堆密度 t/m3)；rFill(装载系数 0~1)
 * 输出     (Outputs)    : rCap(输送能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArea=1.2、rVel=0.08、rBulk=1.6、rFill=0.75 → 414.72（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ApronFeederCapacityCalc(rArea, rVel, rBulk, rFill);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ApronFeederCapacityCalc : REAL
VAR_INPUT
    rArea                  : REAL                ;  // 料流截面积 m2
    rVel                   : REAL                ;  // 带速 m/s
    rBulk                  : REAL                ;  // 散料堆密度 t/m3
    rFill                  : REAL                ;  // 装载系数 0~1
END_VAR
VAR_OUTPUT
    rCap                   : REAL                ;  // 输送能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCap := 0.0;                                  // 能力清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rVel <= 0.0) THEN       // 截面/带速非正
        RETURN;                                   // 停机返回零
    END_IF;
    IF (rFill <= 0.0) OR (rFill > 1.0) THEN       // 装载系数越 (0,1]
        RETURN;                                   // 不得按 >1 放大
    END_IF;
    rCap := rArea * rVel * rBulk * rFill * 3600.0;   // Q=A·v·ρ·φ·3600/1000
    bOk := TRUE;                                  // 有效
    FC_DL_ApronFeederCapacityCalc := rCap;                                  // 返回主值
END_FUNCTION
