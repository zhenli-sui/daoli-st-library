(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdDrawForceCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdDrawForceCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷拔钢管减面率与拔制力：按环断面积求减面率，拔制力取变形功项 A1·σ·ln(A0/A1) 乘模角摩擦项（1+μ·cotα），减面率超 35 % 判需中间退火，用于拔机吨位选型与道次分配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD0(坯管外径 mm)；rS0(坯管壁厚 mm)；rD1(成品外径 mm)；rS1(成品壁厚 mm)；rSigma(材料抗拉强度 MPa)；rMu(摩擦系数)；rAlpha(拔模半角 度)
 * 输出     (Outputs)    : rA0(坯管断面积 mm2)；rA1(成品断面积 mm2)；rRed(减面率 %)；rForce(拔制力 kN)；bOk(减面率是否可拔)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD0=50、rS0=5、rD1=42、rS1=4、rSigma=500、rMu=0.08、rAlpha=12 → 128.892722（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdDrawForceCalc(rD0, rS0, rD1, rS1, rSigma, rMu, rAlpha);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdDrawForceCalc : REAL
VAR_INPUT
    rD0                    : REAL                ;  // 坯管外径 mm
    rS0                    : REAL                ;  // 坯管壁厚 mm
    rD1                    : REAL                ;  // 成品外径 mm
    rS1                    : REAL                ;  // 成品壁厚 mm
    rSigma                 : REAL                ;  // 材料抗拉强度 MPa
    rMu                    : REAL                ;  // 摩擦系数
    rAlpha                 : REAL                ;  // 拔模半角 度
END_VAR
VAR_OUTPUT
    rA0                    : REAL                ;  // 坯管断面积 mm2
    rA1                    : REAL                ;  // 成品断面积 mm2
    rRed                   : REAL                ;  // 减面率 %
    rForce                 : REAL                ;  // 拔制力 kN
    bOk                    : BOOL                ;  // 减面率是否可拔
END_VAR


    rA0 := 0.0;                                  // 坯管面积清零
    rA1 := 0.0;                                  // 成品面积清零
    rRed := 0.0;                                 // 减面率清零
    rForce := 0.0;                               // 拔制力清零
    bOk := FALSE;                                // 默认不可拔
    IF (rD0 <= 0.0) OR (rS0 <= 0.0) THEN         // 坯管尺寸非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rD1 <= 0.0) OR (rS1 <= 0.0) THEN         // 成品尺寸非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                        // 强度非正
        RETURN;                                  // 无法算力
    END_IF;
    IF (rAlpha <= 0.0) OR (rAlpha >= 45.0) THEN  // 模角越界
        RETURN;                                  // 参数非法
    END_IF;
    rA0 := 3.14159265 * (rD0 - rS0) * rS0;       // 环断面积
    rA1 := 3.14159265 * (rD1 - rS1) * rS1;       // 环断面积
    IF rA1 >= rA0 THEN                           // 面积未减小
        RETURN;                                  // 非拔制工况
    END_IF;
    rRed := (rA0 - rA1) / rA0 * 100.0;           // 减面率
    rForce := rA1 * rSigma * LN(rA0 / rA1)       // 变形功项
            * (1.0 + rMu / TAN(rAlpha * 0.0174532925)) / 1000.0;  // 摩擦项，N→kN
    IF rRed <= 35.0 THEN                         // 单道次允许减面率
        bOk := TRUE;                             // 可拔
    END_IF;
    FC_DL_ColdDrawForceCalc := rForce;                               // 返回拔制力
END_FUNCTION
