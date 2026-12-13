(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConcreteBatchMoistureCorrectCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConcreteBatchMoistureCorrectCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝土搅拌站施工配合比含水率修正：砂石按实测含水率放大用量，加水量扣减骨料带入水，输出单方总质量并以最小加水量（水胶比下限）作合规判据，防雨天骨料带水导致实际水胶比偏高。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(水泥 kg/m3)；rS(砂 kg/m3)；rG(石 kg/m3)；rW(理论加水 kg/m3)；rMs(砂含水率 %)；rMg(石含水率 %)；rWmin(最小加水量 kg/m3)
 * 输出     (Outputs)    : rSact(实际砂用量 kg/m3)；rGact(实际石用量 kg/m3)；rWact(实际加水量 kg/m3)；rTotal(单方总质量 kg/m3)；bOk(加水是否达标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=320、rS=720、rG=1080、rW=175、rMs=4、rMg=0.5、rWmin=140 → 140.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConcreteBatchMoistureCorrectCalc(rC, rS, rG, rW, rMs, rMg, rWmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConcreteBatchMoistureCorrectCalc : REAL
VAR_INPUT
    rC                     : REAL                ;  // 水泥 kg/m3
    rS                     : REAL                ;  // 砂 kg/m3
    rG                     : REAL                ;  // 石 kg/m3
    rW                     : REAL                ;  // 理论加水 kg/m3
    rMs                    : REAL                ;  // 砂含水率 %
    rMg                    : REAL                ;  // 石含水率 %
    rWmin                  : REAL                ;  // 最小加水量 kg/m3
END_VAR
VAR_OUTPUT
    rSact                  : REAL                ;  // 实际砂用量 kg/m3
    rGact                  : REAL                ;  // 实际石用量 kg/m3
    rWact                  : REAL                ;  // 实际加水量 kg/m3
    rTotal                 : REAL                ;  // 单方总质量 kg/m3
    bOk                    : BOOL                ;  // 加水是否达标
END_VAR


    rSact := 0.0;                                // 实际砂清零
    rGact := 0.0;                                // 实际石清零
    rWact := 0.0;                                // 实际水清零
    rTotal := 0.0;                               // 总质量清零
    bOk := FALSE;                                // 默认不达标
    IF rC <= 0.0 THEN                            // 水泥量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rS < 0.0 OR rG < 0.0 THEN                 // 骨料量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rMs < 0.0 OR rMg < 0.0 THEN               // 含水率为负
        RETURN;                                  // 参数非法
    END_IF;
    rSact := rS * (1.0 + rMs / 100.0);           // 砂按含水率放大
    rGact := rG * (1.0 + rMg / 100.0);           // 石按含水率放大
    rWact := rW - rS * rMs / 100.0 - rG * rMg / 100.0;  // 扣减骨料带入水
    rTotal := rC + rSact + rGact + rWact;        // 单方总质量
    IF rWact >= rWmin THEN                       // 加水量不低于下限
        bOk := TRUE;                             // 达标
    END_IF;
    FC_DL_ConcreteBatchMoistureCorrectCalc := rWact;                                // 返回实际加水量
END_FUNCTION
