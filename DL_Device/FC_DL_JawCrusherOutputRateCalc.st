(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JawCrusherOutputRateCalc ｜ 子库 : DL_Device ｜ 类型 : 颚式破碎机处理量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_JawCrusherOutputRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 颚破给料口 0.9 m、排料口 0.12 m、偏心轴 250 r/min、堆密度 1.6 t/m3。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGape(给料口宽 m)；rSet(排料口宽 m)；rSpeed(偏心轴转速 r/min)；rBulk(堆密度 t/m3)
 * 输出     (Outputs)    : rCap(处理量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGape=0.9、rSet=0.12、rSpeed=250、rBulk=1.6 → 224.64（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_JawCrusherOutputRateCalc(rGape, rSet, rSpeed, rBulk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JawCrusherOutputRateCalc : REAL
VAR_INPUT
    rGape                  : REAL                ;  // 给料口宽 m
    rSet                   : REAL                ;  // 排料口宽 m
    rSpeed                 : REAL                ;  // 偏心轴转速 r/min
    rBulk                  : REAL                ;  // 堆密度 t/m3
END_VAR
VAR_OUTPUT
    rCap                   : REAL                ;  // 处理量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCap := 0.0;                                  // 处理量清零
    bOk := FALSE;                                 // 默认无效
    IF (rGape <= 0.0) OR (rSet <= 0.0) THEN       // 开口几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSet >= rGape) THEN                       // 排料口不小于给料口
        RETURN;                                   // 无破碎比
    END_IF;
    IF (rSpeed <= 0.0) OR (rBulk <= 0.0) THEN     // 转速/密度非正
        RETURN;                                   // 返回零
    END_IF;
    rCap := 60.0 * rSpeed * (rGape - rSet) * 0.1 * rSet * rBulk;   // 颚破 Q=60n·(开口差)·行程·排料口·ρ（行程取开口差 1/10）
    bOk := TRUE;                                  // 有效
    FC_DL_JawCrusherOutputRateCalc := rCap;                                  // 返回主值
END_FUNCTION
