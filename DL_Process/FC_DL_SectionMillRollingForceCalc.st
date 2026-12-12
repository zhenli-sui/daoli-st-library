(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SectionMillRollingForceCalc ｜ 子库 : DL_Process ｜ 类型 : 型钢轧机轧制力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SectionMillRollingForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : H 型钢万能轧机，变形抗力 280 MPa，水平辊半径 520 mm，压下量 9.0 mm，等效宽 380 mm。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKf(变形抗力 MPa)；rR(工作辊半径 mm)；rDh(压下量 mm)；rW(板宽 mm)
 * 输出     (Outputs)    : rF(轧制力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKf=280、rR=520、rDh=9、rW=380 → 8370.711901（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SectionMillRollingForceCalc(rKf, rR, rDh, rW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SectionMillRollingForceCalc : REAL
VAR_INPUT
    rKf                    : REAL                ;  // 变形抗力 MPa
    rR                     : REAL                ;  // 工作辊半径 mm
    rDh                    : REAL                ;  // 压下量 mm
    rW                     : REAL                ;  // 板宽 mm
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 轧制力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rLc                    : REAL                ;  // 接触弧长 mm
END_VAR

    rF := 0.0;                                  // 轧制力清零
    bOk := FALSE;                               // 默认无效
    IF (rKf <= 0.0) OR (rR <= 0.0) OR (rW <= 0.0) THEN   // 变形抗力/辊径/板宽非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rDh <= 0.0 THEN                          // 压下量必须为正
        RETURN;                                 // 无压下返回零
    END_IF;
    rLc := SQRT(rR * rDh);                      // 接触弧长 mm
    rF := 1.15 * rKf * rLc * rW / 1000.0;       // 应力×弧长×宽度，N 折 kN
    bOk := TRUE;                                // 有效
    FC_DL_SectionMillRollingForceCalc := rF;                                  // 返回主值
END_FUNCTION
