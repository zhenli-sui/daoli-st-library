(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriLivestockThiStressCalc
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   畜舍温湿指数（THI）与热应激分级。
 *   THI 综合干球温度与相对湿度，输出指数值与 0~3 级应激等级，
 *   用于喷淋/风机联动与产奶量损失预警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 THI 经典式（干球温度 + 相对湿度修正项）与奶牛热应激分级阈值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 温度 -20..55 ℃；相对湿度 0..100 %；返回 0 正常 1 轻 2 中 3 重
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rTempC            : REAL ｜ 舍内干球温度 ℃
// [IN] rRhPct            : REAL ｜ 相对湿度 %
// [OUT] rThi              : REAL ｜ 温湿指数
// [OUT] bAlert            : BOOL ｜ 是否达到中度以上应激
// 计算口径 / formula: THI=(1.8T+32)-(0.55-0.0055RH)*(1.8T-26)；<72 正常，72..79 轻，79..84 中，>=84 重
// 调用示例 / usage:
//   nLvl := FC_DL_AgriLivestockThiStressCalc(31.0, 80.0, rThi, bAlert);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriLivestockThiStressCalc : INT
VAR_INPUT
        rTempC  : REAL ;  // 干球温度 ℃
        rRhPct  : REAL ;  // 相对湿度 %

END_VAR
VAR_OUTPUT
        rThi    : REAL ;  // 温湿指数
        bAlert  : BOOL ;  // 中/重度应激

END_VAR
VAR
        rTf     : REAL ;  // 华氏温度
        nLvl    : INT  ;  // 等级暂存
END_VAR
        rThi := 0.0;
        bAlert := FALSE;
        IF (rRhPct < 0.0) OR (rRhPct > 100.0) THEN
            FC_DL_AgriLivestockThiStressCalc := -1;
            RETURN;
        END_IF;
        rTf := 1.8 * rTempC + 32.0;
        (* 关键在于湿度修正项随湿度升高而减小，使 THI 抬升 *)
        rThi := rTf - (0.55 - 0.0055 * rRhPct) * (rTf - 26.0);
        IF rThi < 72.0 THEN
            nLvl := 0;
        ELSIF rThi < 79.0 THEN
            nLvl := 1;
        ELSIF rThi < 84.0 THEN
            nLvl := 2;
        ELSE
            nLvl := 3;
        END_IF;
        bAlert := nLvl >= 2;
        FC_DL_AgriLivestockThiStressCalc := nLvl;
END_FUNCTION
