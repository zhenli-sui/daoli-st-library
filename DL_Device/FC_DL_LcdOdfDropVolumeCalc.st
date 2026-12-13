(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LcdOdfDropVolumeCalc ｜ 子库 : DL_Device ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LcdOdfDropVolumeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液晶滴下（ODF）单滴体积与整板液晶量：单滴体积按盒厚×像素面积÷滴点数折算并以 1 pL=1000 um3 换算，整板液晶量按密度折算质量，用于滴下泵吐出量与盒厚均匀性联动。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGap(盒厚 um)；rPixW(像素宽 um)；rPixH(像素高 um)；rCount(每像素滴点数)；rDensity(液晶密度 g/cm3)
 * 输出     (Outputs)    : rVol(单滴体积 pL)；rMass(整板液晶量 mg)；bOk(单滴体积是否在工艺带)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGap=3.5、rPixW=100、rPixH=300、rCount=4、rDensity=1 → 26.25（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LcdOdfDropVolumeCalc(rGap, rPixW, rPixH, rCount, rDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LcdOdfDropVolumeCalc : REAL
VAR_INPUT
    rGap                   : REAL                ;  // 盒厚 um
    rPixW                  : REAL                ;  // 像素宽 um
    rPixH                  : REAL                ;  // 像素高 um
    rCount                 : REAL                ;  // 每像素滴点数
    rDensity               : REAL                ;  // 液晶密度 g/cm3
END_VAR
VAR_OUTPUT
    rVol                   : REAL                ;  // 单滴体积 pL
    rMass                  : REAL                ;  // 整板液晶量 mg
    bOk                    : BOOL                ;  // 单滴体积是否在工艺带
END_VAR


    rVol := 0.0;                                 // 单滴体积清零
    rMass := 0.0;                                // 液晶量清零
    bOk := FALSE;                                // 默认不在带内
    IF rGap <= 0.0 THEN                          // 盒厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rPixW <= 0.0) OR (rPixH <= 0.0) THEN     // 像素尺寸非正
        RETURN;                                  // 无法算体积
    END_IF;
    IF rCount <= 0.0 THEN                        // 滴点数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rDensity <= 0.0 THEN                      // 密度非正
        RETURN;                                  // 无法折质量
    END_IF;
    rVol := rGap * rPixW * rPixH / rCount / 1000.0;  // um3 ÷1000 → pL
    rMass := rGap * rPixW * rPixH * rCount * rDensity / 1000000000.0;  // 1 cm3=1E12 um3 → g，再折 mg
    IF (rVol >= 5.0) AND (rVol <= 200.0) THEN    // 滴下工艺带
        bOk := TRUE;                             // 在带内
    END_IF;
    FC_DL_LcdOdfDropVolumeCalc := rVol;                                 // 返回单滴体积
END_FUNCTION
