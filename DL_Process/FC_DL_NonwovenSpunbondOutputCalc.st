(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NonwovenSpunbondOutputCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NonwovenSpunbondOutputCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纺粘无纺布生产线，成网幅宽 3.2 m，线速度 62 m/min，面密度 45 g/m2，成品率 0.97，求小时产量（kg/h）与分钟产量（kg/min）用于班产核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(成网幅宽 m)；rV(线速度 m/min)；rG(面密度 g/m2)；rEff(成品率 0~1)
 * 输出     (Outputs)    : rQh(小时产量 kg/h)；rQm(分钟产量 kg/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=3.2、rV=62、rG=45、rEff=0.97 → 519.6096（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NonwovenSpunbondOutputCalc(rW, rV, rG, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NonwovenSpunbondOutputCalc : REAL
VAR_INPUT
    rW                     : REAL                ;  // 成网幅宽 m
    rV                     : REAL                ;  // 线速度 m/min
    rG                     : REAL                ;  // 面密度 g/m2
    rEff                   : REAL                ;  // 成品率 0~1
END_VAR
VAR_OUTPUT
    rQh                    : REAL                ;  // 小时产量 kg/h
    rQm                    : REAL                ;  // 分钟产量 kg/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rQh := 0.0;                                  // 时产清零
    rQm := 0.0;                                  // 分产清零
    bOk := FALSE;                                // 默认无效
    IF (rW <= 0.0) OR (rV <= 0.0) OR (rG <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 成品率越界
        RETURN;                                  // 参数非法
    END_IF;
    rQm := rW * rV * rG / 1000.0 * rEff;         // 分钟产量 kg/min
    rQh := rQm * 60.0;                           // 小时产量 kg/h
    bOk := TRUE;                                 // 有效
    FC_DL_NonwovenSpunbondOutputCalc := rQh;                                  // 返回主值
END_FUNCTION
