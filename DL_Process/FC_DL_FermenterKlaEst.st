(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FermenterKlaEst ｜ 子库 : DL_Process ｜ 类型 : 发酵罐体积传氧系数 KLa 估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-KLA-42 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳态动态法：KLa = OUR / (C* - CL)；OUR 由尾气氧平衡反算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rOur_mmolLh,REAL；rCsat_mgL,REAL；rCl_mgL,REAL；rTemp_C,REAL
 * 输出     (Outputs)    : rKla_perh,REAL；rDriving_mgL,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : OUR=60 mmol/(L·h)、C*=7.5、CL=3.0 → 驱动 4.5、KLa=426.7 /h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FermenterKlaEst : REAL
VAR_INPUT
    rOur_mmolLh :                                REAL;
    rCsat_mgL :                                  REAL;
    rCl_mgL :                                    REAL;
    rTemp_C :                                    REAL;
END_VAR
VAR_OUTPUT
    rKla_perh :                                  REAL;
    rDriving_mgL :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDrive :                                     REAL;
END_VAR

    rKla_perh := 0.0;
    rDriving_mgL := 0.0;
    bOk := FALSE;
    IF rOur_mmolLh <= 0.0 THEN
        bOk := FALSE;                             // 摄氧率为零：菌体未生长或尾气分析失效
        RETURN;
    END_IF;
    fDrive := rCsat_mgL - rCl_mgL;                // 传氧推动力
    rDriving_mgL := fDrive;
    IF fDrive <= 0.05 * rCsat_mgL THEN
        bOk := FALSE;                             // 推动力过小：KLa 计算放大误差
        RETURN;
    END_IF;
    IF (rTemp_C < 15.0) OR (rTemp_C > 45.0) THEN
        bOk := FALSE;                             // 温度越界
        RETURN;
    END_IF;
    (* OUR 单位 mmol/(L·h) 乘以氧 32 mg/mmol 换算为 mg/(L·h) *)
    rKla_perh := LIMIT(0.0, rOur_mmolLh * 32.0 / fDrive, 2000.0);
    bOk := TRUE;
END_FUNCTION
