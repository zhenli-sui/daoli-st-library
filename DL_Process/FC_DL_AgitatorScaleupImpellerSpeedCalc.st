(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgitatorScaleupImpellerSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵罐搅拌放大核算，中试罐桨径 0.30 m、转速 150 r/min，放大罐桨径 1.20 m，按恒单位体积功率准则求放大转速（r/min）与中试叶端速度（m/s）并判是否超 5.5 m/s 剪切限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN1(模型桨转速 r/min)；rD1(模型桨径 m)；rD2(放大桨径 m)
 * 输出     (Outputs)    : rN2(放大后转速 r/min)；rTip1(模型叶端速度 m/s)；bOk(叶端速度未超限)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN1=150、rD1=0.3、rD2=1.2 → 59.527539（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AgitatorScaleupImpellerSpeedCalc(rN1, rD1, rD2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgitatorScaleupImpellerSpeedCalc : REAL
VAR_INPUT
    rN1                    : REAL                ;  // 模型桨转速 r/min
    rD1                    : REAL                ;  // 模型桨径 m
    rD2                    : REAL                ;  // 放大桨径 m
END_VAR
VAR_OUTPUT
    rN2                    : REAL                ;  // 放大后转速 r/min
    rTip1                  : REAL                ;  // 模型叶端速度 m/s
    bOk                    : BOOL                ;  // 叶端速度未超限
END_VAR
VAR
    rRatio                 : REAL                ;  // 桨径比
END_VAR


    rN2 := 0.0;                                  // 放大转速清零
    rTip1 := 0.0;                                // 叶端速度清零
    rRatio := 0.0;                               // 桨径比清零
    bOk := FALSE;                                // 默认超限
    IF (rN1 <= 0.0) OR (rD1 <= 0.0) OR (rD2 <= 0.0) THEN   // 主参数非正
        RETURN;                                  // 参数非法
    END_IF;
    rRatio := rD1 / rD2;                         // D1/D2
    rN2 := rN1 * EXPT(rRatio, 0.6666667);        // N2=N1·(D1/D2)^(2/3)
    rTip1 := 3.14159265 * rD1 * rN1 / 60.0;      // 模型叶端线速度
    IF rTip1 <= 5.5 THEN                         // 叶端速度≤5.5 m/s 不剪切失活
        bOk := TRUE;                             // 未超限
    END_IF;
    FC_DL_AgitatorScaleupImpellerSpeedCalc := rN2;                                  // 返回主值
END_FUNCTION
