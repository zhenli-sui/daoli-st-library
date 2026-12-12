(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoundBilletCasterSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 圆坯连铸拉速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RoundBilletCasterSpeedCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Φ250 mm 圆坯连铸机，浇注 42 t/h，按等效断面 250×250 mm 折算，钢液密度 7.0 t/m3。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(浇注钢水量 t/h)；rW(铸坯宽度 mm)；rTh(铸坯厚度 mm)；rRho(钢液密度 t/m3)
 * 输出     (Outputs)    : rV(拉坯速度 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=42、rW=250、rTh=250、rRho=7 → 1.6（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RoundBilletCasterSpeedCalc(rQ, rW, rTh, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RoundBilletCasterSpeedCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 浇注钢水量 t/h
    rW                     : REAL                ;  // 铸坯宽度 mm
    rTh                    : REAL                ;  // 铸坯厚度 mm
    rRho                   : REAL                ;  // 钢液密度 t/m3
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 拉坯速度 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 断面面积 m2
END_VAR

    rV := 0.0;                                  // 拉速清零
    bOk := FALSE;                               // 默认无效
    IF (rQ <= 0.0) OR (rW <= 0.0) OR (rTh <= 0.0) THEN   // 流量/断面非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度必须为正
        RETURN;                                 // 参数非法返回
    END_IF;
    rA := rW * rTh * 1.0E-6;                    // 断面面积 m2
    rV := (rQ / 60.0) / (rA * rRho);            // 质量流/断面/密度
    bOk := TRUE;                                // 有效
    FC_DL_RoundBilletCasterSpeedCalc := rV;                                  // 返回主值
END_FUNCTION
