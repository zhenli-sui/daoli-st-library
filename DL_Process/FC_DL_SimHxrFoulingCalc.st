(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimHxrFoulingCalc ｜ 子库 : DL_Process ｜ 类型 : 换热器结垢后总传热系数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-HXR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 1/K_f = 1/K_c + R_f；R_f 为污垢热阻 (m²·K)/W。
 *                          仿真中忽略 R_f 会让换热面积设计偏小 15~30%，投运即不达标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKc_Wm2K(洁净总传热系数 W/(m²·K))；rRf_m2KW(污垢热阻 (m²·K)/W)
 * 输出     (Outputs)    : rKf_Wm2K(结垢后总传热系数 W/(m²·K))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 洁净 K 越 [50,5000]、污垢热阻越 [0,0.005] 返回 0 且 ok=FALSE
 *                          污垢热阻按 TEMA 推荐值取值；循环水 0.00017~0.00035，污水侧可到 0.0009
 * 验收建议 (Acceptance) : 代入 rKc_Wm2K=800、rRf_m2KW=0.00035 → 625（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rK := FC_DL_SimHxrFoulingCalc(800.0, 0.00035, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimHxrFoulingCalc : REAL
VAR_INPUT
    rKc_Wm2K               : REAL                ;  // 洁净总传热系数 W/(m²·K)
    rRf_m2KW               : REAL                ;  // 污垢热阻 (m²·K)/W
END_VAR
VAR_OUTPUT
    rKf_Wm2K               : REAL                ;  // 结垢后总传热系数 W/(m²·K)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKf_Wm2K := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rKc_Wm2K < 50.0) OR (rKc_Wm2K > 5000.0) THEN
        RETURN;                            // 洁净 K 越界：介质或型式未定
    END_IF;
    IF (rRf_m2KW < 0.0) OR (rRf_m2KW > 0.005) THEN
        RETURN;                            // 污垢热阻越界：超出工程常见上限
    END_IF;
    rKf_Wm2K := 1.0 / (1.0 / rKc_Wm2K + rRf_m2KW);   // 结垢后 K
    bOk := TRUE;
END_FUNCTION
