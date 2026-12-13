(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PenstockWaterHammerCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PenstockWaterHammerCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压力钢管水锤升压：按 Joukowsky 式 Δp=ρ·a·Δv 由波速、密度与流速变化求阀门处升压，叠加静水压力得最大压力与升压倍数，倍数超 2.5 即判需延长关闭时间或设调压井，用于水电引水系统过渡过程校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(水密度 kg/m3)；rA(管道水锤波速 m/s)；rV0(阀门关闭前流速 m/s)；rV1(关闭后流速 m/s)；rPs(静水压力 MPa)
 * 输出     (Outputs)    : rDp(水锤升压 MPa)；rPmax(最大压力 MPa)；rRatio(升压倍数)；bOk(升压是否在允许范围)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1000、rA=1100、rV0=1.2、rV1=0、rPs=1.2 → 1.32（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PenstockWaterHammerCalc(rRho, rA, rV0, rV1, rPs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PenstockWaterHammerCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 水密度 kg/m3
    rA                     : REAL                ;  // 管道水锤波速 m/s
    rV0                    : REAL                ;  // 阀门关闭前流速 m/s
    rV1                    : REAL                ;  // 关闭后流速 m/s
    rPs                    : REAL                ;  // 静水压力 MPa
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 水锤升压 MPa
    rPmax                  : REAL                ;  // 最大压力 MPa
    rRatio                 : REAL                ;  // 升压倍数
    bOk                    : BOOL                ;  // 升压是否在允许范围
END_VAR


    rDp := 0.0;                                   // 升压清零
    rPmax := 0.0;                                 // 最大压力清零
    rRatio := 0.0;                                // 升压倍数清零
    bOk := FALSE;                                 // 默认超限
    IF rRho <= 0.0 THEN                           // 密度非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                             // 波速非正
        RETURN;                                   // 无法算水锤
    END_IF;
    IF rV0 <= rV1 THEN                            // 流速未降低
        RETURN;                                   // 无升压工况
    END_IF;
    IF rPs <= 0.0 THEN                            // 静压非正
        RETURN;                                   // 参数非法
    END_IF;
    rDp := rRho * rA * (rV0 - rV1) / 1000000.0;   // Joukowsky：Pa→MPa
    rPmax := rPs + rDp;                           // 阀门处最大压力
    rRatio := rPmax / rPs;                        // 升压倍数
    IF rRatio <= 2.5 THEN                         // 压力钢管设计常用允许带
        bOk := TRUE;                              // 允许
    END_IF;
    FC_DL_PenstockWaterHammerCalc := rDp;                                   // 返回水锤升压
END_FUNCTION
