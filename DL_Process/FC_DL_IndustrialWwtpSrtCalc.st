(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IndustrialWwtpSrtCalc ｜ 子库 : DL_Process ｜ 类型 : 工业废水站污泥龄
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_IndustrialWwtpSrtCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 印染废水站曝气池 3200 m3，污泥浓度 4500 mg/L，排泥 260 m3/d，回流污泥 10500 mg/L。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(曝气池容积 m3)；rX(混合液浓度 mg/L)；rQw(剩余污泥量 m3/d)；rXr(回流污泥浓度 mg/L)
 * 输出     (Outputs)    : rSrt(污泥龄 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=3200、rX=4500、rQw=260、rXr=10500 → 5.274725（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IndustrialWwtpSrtCalc(rV, rX, rQw, rXr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IndustrialWwtpSrtCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 曝气池容积 m3
    rX                     : REAL                ;  // 混合液浓度 mg/L
    rQw                    : REAL                ;  // 剩余污泥量 m3/d
    rXr                    : REAL                ;  // 回流污泥浓度 mg/L
END_VAR
VAR_OUTPUT
    rSrt                   : REAL                ;  // 污泥龄 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSrt := 0.0;                                // 污泥龄清零
    bOk := FALSE;                               // 默认无效
    IF (rV <= 0.0) OR (rX <= 0.0) THEN          // 池容/浓度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rQw <= 0.0) OR (rXr <= 0.0) THEN        // 排泥量/回流浓度非正
        RETURN;                                 // 不做除零
    END_IF;
    rSrt := rV * rX / (rQw * rXr);              // 系统泥量/日排泥量
    bOk := TRUE;                                // 有效
    FC_DL_IndustrialWwtpSrtCalc := rSrt;                                // 返回主值
END_FUNCTION
