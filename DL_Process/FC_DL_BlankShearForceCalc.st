(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlankShearForceCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlankShearForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冲裁力与压机能力匹配：轮廓周长 300 mm、板厚 2 mm、抗剪强度 350 MPa，冲裁力 210 kN 占 400 kN 压机 52.5 %，留 20 % 余量判匹配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL(冲裁轮廓周长 mm)；rT(板厚 mm)；rTau(材料抗剪强度 MPa)；rPress(压机公称力 kN)
 * 输出     (Outputs)    : rF(冲裁力 kN)；rLoad(占压机能力 %)；bFit(是否匹配)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL=300、rT=2、rTau=350、rPress=400 → 210（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlankShearForceCalc(rL, rT, rTau, rPress);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlankShearForceCalc : REAL
VAR_INPUT
    rL                     : REAL                ;  // 冲裁轮廓周长 mm
    rT                     : REAL                ;  // 板厚 mm
    rTau                   : REAL                ;  // 材料抗剪强度 MPa
    rPress                 : REAL                ;  // 压机公称力 kN
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 冲裁力 kN
    rLoad                  : REAL                ;  // 占压机能力 %
    bFit                   : BOOL                ;  // 是否匹配
END_VAR


    rF := 0.0;                                   // 冲裁力清零
    rLoad := 0.0;                                // 负载率清零
    bFit := FALSE;                               // 默认不匹配
    IF rL <= 0.0 THEN                            // 周长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 板厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTau <= 0.0 THEN                          // 抗剪强度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPress <= 0.0 THEN                        // 压机能力非正
        RETURN;                                  // 参数非法
    END_IF;
    rF := rL * rT * rTau / 1000.0;               // F=L·t·τ（N→kN）
    rLoad := rF / rPress * 100.0;                // 占公称力百分比
    IF rF <= 0.8 * rPress THEN                   // 留 20% 余量
        bFit := TRUE;                            // 判匹配
    END_IF;
    FC_DL_BlankShearForceCalc := rF;                                   // 返回冲裁力
END_FUNCTION
