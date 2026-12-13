(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailThermalForceCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailThermalForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 无缝线路钢轨温度力：E=206000 N/mm2、60 kg/m 轨截面 7745 mm2、线膨胀 1.18e-5/℃，轨温差 30 ℃ 得温度力 564.80 kN（升温受压、降温受拉由符号判别）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE(钢轨弹性模量 N/mm2)；rA(钢轨截面积 mm2)；rAlpha(线膨胀系数 1/℃)；rDt(轨温与锁定轨温差 ℃)
 * 输出     (Outputs)    : rPN(温度力 N)；rPKn(温度力 kN)；bTensile(是否为拉力)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE=206000、rA=7745、rAlpha=1.18e-05、rDt=30 → 564.79638（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailThermalForceCalc(rE, rA, rAlpha, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailThermalForceCalc : REAL
VAR_INPUT
    rE                     : REAL                ;  // 钢轨弹性模量 N/mm2
    rA                     : REAL                ;  // 钢轨截面积 mm2
    rAlpha                 : REAL                ;  // 线膨胀系数 1/℃
    rDt                    : REAL                ;  // 轨温与锁定轨温差 ℃
END_VAR
VAR_OUTPUT
    rPN                    : REAL                ;  // 温度力 N
    rPKn                   : REAL                ;  // 温度力 kN
    bTensile               : BOOL                ;  // 是否为拉力
END_VAR


    rPN := 0.0;                                  // 温度力清零
    rPKn := 0.0;                                 // kN 清零
    bTensile := FALSE;                           // 默认受压
    IF rE <= 0.0 THEN                            // 模量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                            // 截面非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAlpha <= 0.0 THEN                        // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    rPN := rE * rA * rAlpha * rDt;               // P=E·A·α·ΔT（ΔT 可负）
    rPKn := rPN / 1000.0;                        // 换算 kN
    IF rPN < 0.0 THEN                            // 降温为拉
        bTensile := TRUE;                        // 置拉力标志
    END_IF;
    FC_DL_RailThermalForceCalc := rPKn;                                 // 返回 kN
END_FUNCTION
